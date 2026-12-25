# What the MCP endpoint tells Claude about the database: the written guide in config/mcp_guide.md,
# plus the tables, columns and links read from the live database, so new ones appear by themselves.
# Table descriptions and the meaning of each link are shared with the Database map page.
class ResearchGuide
  COMMON_VALUES = 25 # a column with this many different values or fewer is listed in full
  TYPE_NAMES = { "character varying" => "text", "bigint" => "integer", "timestamp without time zone" => "timestamp" }.freeze

  # Everything mcp_reader can read.
  TABLES_SQL = <<~SQL.freeze
    SELECT c.relname AS name FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relkind IN ('r', 'v', 'm') AND has_table_privilege(c.oid, 'SELECT') ORDER BY 1
  SQL

  COLUMNS_SQL = <<~SQL.freeze
    SELECT c.relname AS table, a.attname AS name, format_type(a.atttypid, NULL) AS type, f.confrelid::regclass::text AS target
    FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace JOIN pg_attribute a ON a.attrelid = c.oid
    LEFT JOIN pg_constraint f ON f.contype = 'f' AND f.conrelid = c.oid AND f.conkey = ARRAY[a.attnum]
    WHERE n.nspname = 'public' AND c.relkind IN ('r', 'v', 'm') AND has_table_privilege(c.oid, 'SELECT')
      AND a.attnum > 0 AND NOT a.attisdropped AND a.attname NOT IN ('created_at', 'updated_at')
    ORDER BY c.relname, a.attnum
  SQL

  def self.overview
    tables = table_names
    counts = ResearchDatabase.select_all(tables.map { |t| "SELECT '#{t}' AS name, count(*) AS rows FROM #{quote(t)}" }.join(" UNION ALL ")).to_h { |r| r.values_at("name", "rows") }
    columns = all_columns
    list = tables.map do |table|
      "#{heading(table)} (#{counts[table]} rows)\n  #{columns[table].map { |c| column_summary(c) }.join(', ')}"
    end
    "#{File.read(Rails.root.join('config/mcp_guide.md'))}\n## All tables\n\n" \
      "Columns are text unless marked. `a → b` means column a holds an id of table b. Every table also has created_at and\n" \
      "updated_at: when the record was typed in, which says nothing about the manuscript.\n\n#{list.join("\n\n")}\n"
  end

  # Each column of the given tables: its type, how many rows have it filled in, and its values.
  def self.describe(tables)
    known = table_names
    unknown = tables - known
    raise ResearchDatabase::Error, "No such table: #{unknown.join(', ')}. The tables are: #{known.join(', ')}." if unknown.any?
    columns = all_columns
    tables.map { |t| describe_table(t, columns[t]) }.join("\n\n")
  end

  class << self
    private

    def quote(name)
      PG::Connection.quote_ident(name)
    end

    def table_names
      ResearchDatabase.select_all(TABLES_SQL).map { |r| r["name"] }
    end

    # { table => its columns }. A few links have no foreign key, but their names show the target.
    def all_columns
      tables = ResearchDatabase.select_all(COLUMNS_SQL).group_by { |r| r["table"] }
      tables.each_value do |columns|
        columns.each do |c|
          implied = c["name"].delete_suffix("_id").pluralize if c["name"].end_with?("_id")
          c["target"] ||= implied if tables.key?(implied)
        end
      end
    end

    def heading(table)
      description = DatabaseMap::TABLES.dig(table, 3)
      description.present? ? "#{table}: #{description}" : table
    end

    def column_summary(column)
      name = sql_name(column)
      return "#{name} → #{column['target']}#{link_meaning(column)}" if column["target"]
      type = type_name(column)
      type == "text" ? name : "#{name} (#{type})"
    end

    # As it has to be written in SQL: "ISBN" only works in quotes.
    def sql_name(column)
      column["name"].match?(/\A[a-z_][a-z0-9_]*\z/) ? column["name"] : quote(column["name"])
    end

    def link_meaning(column)
      role = DatabaseMap::ROLES["#{column['table']}.#{column['name']}"]
      " (#{role})" if role.is_a?(String)
    end

    def type_name(column)
      TYPE_NAMES[column["type"]] || column["type"]
    end

    def describe_table(table, columns)
      total = ResearchDatabase.select_all("SELECT count(*) AS n FROM #{quote(table)}").first["n"]
      profiles = profile_columns(table, columns)
      lines = columns.map do |c|
        target = " → #{c['target']}#{link_meaning(c)}" if c["target"]
        "- #{sql_name(c)} (#{type_name(c)})#{target}: #{profiles[c['name']]}"
      end
      "#{heading(table)}\n#{total} rows. Blank and NULL values are counted as not filled in.\n#{lines.join("\n")}"
    end

    # One query for the whole table: each column's most common values, as text.
    def profile_columns(table, columns)
      parts = columns.map do |c|
        <<~SQL
          (SELECT '#{c['name']}' AS name, v, n, sum(n) OVER () AS filled, count(*) OVER () AS different
           FROM (SELECT left(#{quote(c['name'])}::text, 100) AS v, count(*) AS n FROM #{quote(table)}
                 WHERE #{quote(c['name'])}::text <> '' GROUP BY 1) values_of
           ORDER BY n DESC, v LIMIT #{COMMON_VALUES})
        SQL
      end
      rows = ResearchDatabase.select_all(parts.join(" UNION ALL ")).group_by { |r| r["name"] }
      columns.to_h { |c| [c["name"], profile_text(c, rows[c["name"]])] }
    end

    def profile_text(column, values)
      return "never filled in" if values.blank?
      filled, different = values.first.values_at("filled", "different").map(&:to_i)
      text = "#{filled} filled in"
      return text if column["target"] || column["name"] == "id"
      if different <= COMMON_VALUES
        "#{text}; values: #{values.map { |v| "#{v['v'].inspect} (#{v['n']})" }.join(', ')}"
      else
        "#{text}, #{different} different; e.g. #{values.first(3).map { |v| v['v'].inspect }.join(', ')}"
      end
    end
  end
end
