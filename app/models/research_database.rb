# Read-only SQL access to the research tables, for the MCP endpoint (McpController).
#
# Anyone can reach /mcp and send any SQL, so nothing here relies on inspecting the SQL. Queries run
# as a separate database login (mcp_reader, made by bin/setup-mcp-reader) that can only read the
# content tables: it has no access to accounts, the change log or saved grid views, and can't write.
# On top of that, every query gets:
#   - its own connection, closed afterwards, so no setting carries over to the next one;
#   - a read-only transaction that is never committed;
#   - a cursor, which PostgreSQL only opens for a SELECT;
#   - limits on time, rows and characters. mcp_reader may only have two connections at once, so
#     queries can't take up all of the site's (three) web processes.
class ResearchDatabase
  URL_FILE = Rails.root.join("config/mcp_database_url") # on the server only, not in git

  TIMEOUT = 10 # seconds, for the whole query
  DEFAULT_ROWS = 200
  MAX_ROWS = 2_000
  # Claude Code accepts about 25,000 tokens per result and claude.ai about 150,000 characters.
  MAX_CHARACTERS = 50_000
  FETCH_SIZE = 100

  # A problem to report back to Claude, in words that help it correct the query.
  class Error < StandardError; end

  # Runs one SELECT. Returns { columns:, rows:, total_rows: (nil if unknown), truncated: }.
  def self.query(sql, max_rows: DEFAULT_ROWS)
    max_rows = max_rows.to_i.clamp(1, MAX_ROWS)
    sql = sql.to_s.strip.sub(/[;\s]+\z/, "")
    raise Error, "The query is empty." if sql.empty?

    connect do |conn|
      deadline = now + TIMEOUT
      conn.exec("BEGIN READ ONLY")
      limit_time(conn, deadline)
      columns = column_names(conn, sql)
      open_cursor(conn, sql, columns.size)
      rows, unread = fetch_rows(conn, max_rows, deadline)
      total = unread ? count_rest(conn, rows.size + unread, deadline) : rows.size
      { columns: columns, rows: rows, total_rows: total, truncated: total != rows.size }
    end
  end

  # Rows as hashes, for the queries written in this app (see ResearchGuide).
  def self.select_all(sql, params = [])
    connect do |conn|
      conn.exec("BEGIN READ ONLY")
      conn.exec_params(sql, params).to_a
    end
  end

  class << self
    private

    def connect
      conn = open_connection
      yield conn
    rescue PG::QueryCanceled
      raise Error, "The query took longer than #{TIMEOUT} seconds and was stopped. Check for a missing join condition, or narrow it down."
    rescue PG::OutOfMemory, PG::ProgramLimitExceeded, PG::DiskFull, PG::ConfigurationLimitExceeded
      raise Error, "The query needed too much memory. Return fewer or smaller values."
    rescue PG::ConnectionBad, PG::UnableToSend => e
      Rails.logger.error("ResearchDatabase: #{e.class}: #{e.message}")
      raise Error, "The database can't be reached right now. Try again in a minute."
    rescue PG::InsufficientPrivilege => e
      raise Error, "#{e.message.strip}\nOnly SELECT on the research tables is allowed; database_guide lists them."
    rescue PG::Error, ArgumentError, EncodingError => e # ArgumentError: a null byte in the SQL
      raise Error, e.message.strip
    ensure
      conn&.close
    end

    # Both of mcp_reader's connections may be in use for a moment (Claude often sends several
    # queries at once), so try again briefly before giving up.
    def open_connection(attempts = 4)
      url = ENV["MCP_DATABASE_URL"].presence || (File.read(URL_FILE).strip if File.exist?(URL_FILE))
      raise Error, "Database access for Claude isn't set up on this server (see bin/setup-mcp-reader)." if url.blank?
      PG.connect(url, connect_timeout: 3, application_name: "mcp")
    rescue PG::ConnectionBad => e
      raise unless e.message.include?("too many connections")
      raise Error, "The database is busy with other queries. Try again in a few seconds." if (attempts -= 1).zero?
      sleep 0.1
      retry
    end

    # The names as written in the query. Two columns can share a name, so rows are lists, not hashes.
    # Preparing also refuses more than one statement.
    def column_names(conn, sql)
      conn.prepare("query", sql)
      result = conn.describe_prepared("query")
      raise Error, "Only a SELECT that returns columns can be run." if result.nfields.zero?
      result.fields
    end

    # Each row arrives as one JSON list, cut off in the database if it is too long to return.
    def open_cursor(conn, sql, column_count)
      aliases = Array.new(column_count) { |i| "c#{i}" }.join(", ")
      conn.exec_params(<<~SQL, [])
        DECLARE result NO SCROLL CURSOR FOR SELECT left(row_to_json(r)::text, #{MAX_CHARACTERS + 1}) FROM (
        #{sql}
        ) AS r(#{aliases})
      SQL
    rescue PG::SyntaxError # the SQL itself was fine when prepared, so it isn't something a cursor can read
      raise Error, "Only SELECT queries can be run (they may start with WITH)."
    end

    # Returns the rows and, if it stopped early, how many rows it had fetched but not used.
    def fetch_rows(conn, max_rows, deadline)
      rows = []
      characters = 0
      loop do
        limit_time(conn, deadline)
        batch = conn.exec("FETCH #{FETCH_SIZE} FROM result").column_values(0)
        batch.each_with_index do |json, i|
          characters += json.length
          if rows.size == max_rows || characters > MAX_CHARACTERS
            raise Error, "The first row alone is over #{MAX_CHARACTERS} characters. Select fewer columns, or shorten long ones with left(column, 500)." if rows.empty?
            return [rows, batch.size - i]
          end
          rows << JSON.parse(json).values
        end
        return [rows, nil] if batch.size < FETCH_SIZE
      end
    end

    # How many rows there are in all, or nil if counting them takes too long.
    def count_rest(conn, fetched, deadline)
      limit_time(conn, deadline)
      fetched + conn.exec("MOVE FORWARD ALL FROM result").cmd_tuples
    rescue PG::QueryCanceled
      nil
    end

    def limit_time(conn, deadline)
      milliseconds = ((deadline - now) * 1000).to_i.clamp(1, TIMEOUT * 1000)
      conn.exec("SET LOCAL statement_timeout = #{milliseconds}")
    end

    def now
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end
  end
end
