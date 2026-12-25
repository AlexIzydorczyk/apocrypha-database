# The log of requests to /mcp: what was asked, how it went, and which program asked. It is there to
# show which queries are slow or fail, so the guide (config/mcp_guide.md) and tables can be improved.
#
# One row for each tool call, and one ("connect") each time a client introduces itself. IP addresses
# are personal data: this table must stay in PRIVATE_TABLES in bin/setup-mcp-reader.
#
# action             run_query, describe_tables, database_guide or connect
# question           what the person wants to know, in Claude's words (Claude may leave it out)
# query              the SQL, or the names of the tables to describe
# rows_total         rows the query found; empty if it returned only some and counting took too long
# client_name        the program, e.g. "Anthropic/ClaudeAI" or "claude-code"
# ip_address         the person's own for Claude Code; Anthropic's for claude.ai and the Claude apps
# details            anything else the client sent: other headers, and the "_meta" part of the request
class McpRequest < ApplicationRecord
  KEEP_FOR = 1.year
  KEEP_NEWEST = 50_000
  PRUNE_EVERY = 500 # requests

  MAX_QUERY = 10_000 # characters
  MAX_TEXT = 1_000
  MAX_DETAILS = 4_000

  CONNECT_METHODS = %w[initialize server/discover].freeze
  META = "io.modelcontextprotocol/".freeze
  # Headers that say nothing about the client, or have a column of their own.
  BORING_HEADERS = %w[HOST CONNECTION VERSION ACCEPT ACCEPT_ENCODING CONTENT_LENGTH CONTENT_TYPE TRANSFER_ENCODING USER_AGENT
                      X_FORWARDED_PROTO MCP_METHOD MCP_NAME MCP_PROTOCOL_VERSION].freeze
  PRIVATE_HEADERS = /COOKIE|AUTH|TOKEN|SECRET|KEY|PASSW/

  # Never raises: a problem with the log must not cost anyone their answer.
  def self.record(request, reply, milliseconds)
    message = request.request_parameters
    return unless message["method"] == "tools/call" || CONNECT_METHODS.include?(message["method"])

    entry = create!(client_columns(request, message).merge(outcome_columns(message, reply), duration_ms: milliseconds))
    prune(entry.id) if (entry.id % PRUNE_EVERY).zero?
  rescue ActionDispatch::Http::Parameters::ParseError
    nil # the request wasn't JSON
  rescue StandardError => e
    Rails.logger.error("McpRequest: could not log a request: #{e.class}: #{e.message.to_s.truncate(300)}")
  end

  class << self
    private

    def client_columns(request, message)
      params = as_hash(message["params"])
      meta = as_hash(params["_meta"])
      client = as_hash(params["clientInfo"] || meta["#{META}clientInfo"])
      {
        client_name: clean(client["name"]),
        client_version: clean(client["version"]),
        protocol_version: clean(params["protocolVersion"] || meta["#{META}protocolVersion"] || request.headers["Mcp-Protocol-Version"]),
        user_agent: clean(request.user_agent),
        ip_address: request.ip, # not remote_ip, which believes whatever X-Forwarded-For the client sends
        details: details(request, meta),
      }
    end

    def outcome_columns(message, reply)
      params = as_hash(message["params"])
      arguments = as_hash(params["arguments"])
      reply = parse(reply)
      result = as_hash(reply["result"])
      text = Array(result["content"]).filter_map { |part| part["text"] }.join("\n")
      failure = reply["error"] ? as_hash(reply["error"]).values_at("message", "data").compact.join(": ") : (text if result["isError"])
      table = message["method"] == "tools/call" && params["name"] == "run_query" && !failure ? parse(text) : {}
      {
        action: message["method"] == "tools/call" ? clean(params["name"]) || "(none)" : "connect",
        question: clean(arguments["question"]),
        query: clean(arguments["sql"] || Array(arguments["tables"]).join(", "), MAX_QUERY),
        rows_returned: table["rows"]&.size,
        rows_total: table["total_rows"],
        error: clean(failure),
        response_characters: text.length,
      }
    end

    def details(request, meta)
      headers = request.headers.env.filter_map do |name, value|
        next unless name.start_with?("HTTP_") && value.is_a?(String)
        name = name.delete_prefix("HTTP_")
        [name.downcase.tr("_", "-"), clean(value)] unless BORING_HEADERS.include?(name) || name.match?(PRIVATE_HEADERS)
      end
      details = { headers: headers.to_h, meta: meta.except("#{META}clientInfo", "#{META}protocolVersion") }.compact_blank
      json = details.to_json.gsub(/(?<!\\)((?:\\\\)*)\\u0000/, '\1') # PostgreSQL can't store null characters
      json.length > MAX_DETAILS ? { left_out: "#{json.length} characters" } : JSON.parse(json)
    end

    def prune(newest_id)
      where(created_at: ...KEEP_FOR.ago).or(where(id: ..(newest_id - KEEP_NEWEST))).delete_all
    end

    def clean(value, length = MAX_TEXT)
      value.to_s.dup.force_encoding(Encoding::UTF_8).scrub.delete("\0").strip.truncate(length).presence
    end

    def as_hash(value)
      value.is_a?(Hash) ? value : {}
    end

    def parse(json)
      as_hash(JSON.parse(json))
    rescue JSON::ParserError
      {}
    end
  end
end
