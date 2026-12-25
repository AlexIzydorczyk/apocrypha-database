# /mcp: lets Claude (or any MCP client) query the research tables. No sign-in, read-only.
# See "Asking questions with Claude" in README.md, and ResearchDatabase for how it is kept safe.
#
# Every query is logged with what is known about who sent it: see McpRequest.
#
# Not an ApplicationController: that one requires a sign-in, and clears the grid cache on every POST.
class McpController < ActionController::API
  wrap_parameters false

  SITE = "https://apocrypharius.com".freeze

  INSTRUCTIONS = <<~TEXT.freeze
    Apocrypharius is a research database of medieval apocryphal texts: the manuscripts that contain them, the medieval
    booklists that mention them, and where those manuscripts were made, owned and kept. Call database_guide before the
    first query of a conversation: it explains how the tables connect and which fields are misleading. Then answer
    questions by writing PostgreSQL SELECT queries for run_query. Records are incomplete, so say how many were left out
    of an answer and why.
  TEXT

  READ_ONLY = { read_only_hint: true, destructive_hint: false, idempotent_hint: true, open_world_hint: false }.freeze

  def self.text(string)
    MCP::Tool::Response.new([{ type: "text", text: string }])
  end

  # Problems with a query go back to Claude as a tool error, so it can fix the query and try again.
  def self.answer
    text(yield)
  rescue ResearchDatabase::Error => e
    MCP::Tool::Response.new([{ type: "text", text: e.message }], error: true)
  end

  TOOLS = [
    MCP::Tool.define(
      name: "database_guide",
      title: "Database guide",
      description: "Explains the Apocrypharius database: what each table and column holds, how the tables connect, " \
                   "ready-made SQL for the common joins, and pitfalls. Call this once before using run_query.",
      input_schema: { properties: {} },
      annotations: READ_ONLY,
    ) { |**| McpController.answer { ResearchGuide.overview } },

    MCP::Tool.define(
      name: "describe_tables",
      title: "Describe tables",
      description: "For each column of the given tables: how many rows have it filled in, and its values (all of them " \
                   "if there are few, otherwise examples). Use it to check whether a field has enough data to answer " \
                   "a question, and how its values are written before filtering on them.",
      input_schema: {
        properties: { tables: { type: "array", items: { type: "string" }, minItems: 1, maxItems: 6, description: "Table names, e.g. [\"manuscripts\", \"locations\"]" } },
        required: ["tables"],
      },
      annotations: READ_ONLY,
    ) { |tables:, **| McpController.answer { ResearchGuide.describe(tables.uniq) } },

    MCP::Tool.define(
      name: "run_query",
      title: "Run a query",
      description: "Runs one read-only PostgreSQL 16 SELECT (joins, CTEs, aggregates and window functions are all fine) and " \
                   "returns JSON: columns, rows (lists in column order), total_rows, and truncated. Call database_guide " \
                   "first. Limits: #{ResearchDatabase::TIMEOUT} seconds, #{ResearchDatabase::MAX_ROWS} rows and about " \
                   "#{ResearchDatabase::MAX_CHARACTERS / 1000},000 characters per call. If truncated is true, total_rows " \
                   "says how many rows there are (null if unknown): aggregate, select fewer columns, or page with ORDER BY and OFFSET. " \
                   "Queries are logged so the site's editors can improve the database and its guide.",
      input_schema: {
        properties: {
          question: { type: "string", description: "The question this query helps answer, in one short sentence. Use the same wording for every query about that question. It is logged, so leave out names of, and personal details about, the person asking." },
          sql: { type: "string", description: "One SELECT statement" },
          max_rows: { type: "integer", minimum: 1, maximum: ResearchDatabase::MAX_ROWS, description: "Most rows to return (default #{ResearchDatabase::DEFAULT_ROWS})" },
        },
        required: ["sql"],
      },
      annotations: READ_ONLY,
    ) { |sql:, max_rows: ResearchDatabase::DEFAULT_ROWS, **| McpController.answer { ResearchDatabase.query(sql, max_rows: max_rows).to_json } },
  ].freeze

  # Stateless, so it doesn't matter which web process answers. The Host/Origin check guards servers on
  # someone's own computer or behind a sign-in; this one is public and has neither. Subscriptions
  # would hold a web process open, and there is nothing to subscribe to.
  TRANSPORT = MCP::Server::Transports::StreamableHTTPTransport.new(
    MCP::Server.new(
      name: "apocrypharius", title: "Apocrypharius", version: "1.0.0", website_url: SITE,
      instructions: INSTRUCTIONS, tools: TOOLS, capabilities: { tools: {} },
    ),
    stateless: true,
    enable_json_response: true,
    serve_subscriptions_listen: false,
    dns_rebinding_protection: false,
    max_request_bytes: 128.kilobytes,
  )

  def handle
    return render(plain: visitor_note) if request.get? && request.headers["Accept"].to_s.include?("text/html")

    started = Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond)
    status, headers, body = TRANSPORT.handle_request(request)
    McpRequest.record(request, Array(body).join, Process.clock_gettime(Process::CLOCK_MONOTONIC, :millisecond) - started)

    headers = headers.transform_keys(&:downcase)
    self.status = status
    self.content_type = headers.delete("content-type") || "application/json"
    self.headers.merge!(headers)
    self.response_body = body
  end

  private

  # Keeps the queries themselves out of the web server's log; McpRequest has them.
  def append_info_to_payload(payload)
    super
    payload[:params] = { "method" => request.filtered_parameters["method"].to_s.truncate(50) }
  end

  # For someone who opens the address in a browser.
  def visitor_note
    "This address is for Claude, not for a browser.\n\n" \
      "To ask Claude questions about the Apocrypharius database, open Claude's connector settings, choose\n" \
      "\"Add custom connector\", and paste #{SITE}/mcp as the address. No sign-in is needed.\n\n" \
      "Queries are logged, with the address and program they came from, to improve the database.\n"
  end
end
