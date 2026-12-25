# Grid rows take 0.1 to 0.5 seconds to build, so they are kept and reused until the data changes.
# That is noticed in two ways:
#   - every request that can change data calls data_changed! (see ApplicationController), so an
#     editor sees their own change at once;
#   - PostgreSQL counts every row added, changed or deleted, so changes made outside the website
#     (console, scripts) are noticed too, within about 10 seconds.
# A deploy starts afresh, since entries are tied to the deployed revision.
#
# Each grid has one entry that is overwritten, so old versions don't pile up on disk.
module GridCache
	VERSION_KEY = "grid_cache/data_version"
	MAX_AGE = 1.week
	REVISION = begin
		File.read(Rails.root.join("REVISION")).strip
	rescue Errno::ENOENT
		"no-revision"
	end

	# Tables that no grid shows. (Signing in changes users, for example.)
	OTHER_TABLES = %w[users user_grid_states change_logs mcp_requests].freeze
	CHANGES_SQL = <<~SQL.freeze
		SELECT sum(n_tup_ins + n_tup_upd + n_tup_del) FROM pg_stat_user_tables
		WHERE relname NOT IN (#{OTHER_TABLES.map { |t| "'#{t}'" }.join(", ")})
	SQL

	# The rows as JSON, from the block or kept from before. They must be the same for every viewer.
	def self.fetch(name)
		version = [REVISION, Rails.cache.fetch(VERSION_KEY) { SecureRandom.hex(8) }, ActiveRecord::Base.connection.select_value(CHANGES_SQL).to_s]
		key = "grid_cache/#{name}"
		entry = Rails.cache.read(key)
		return entry[:value] if entry.is_a?(Hash) && entry[:version] == version

		value = yield.to_str
		Rails.cache.write(key, { version: version, value: value }, expires_in: MAX_AGE, compress: false)
		value
	end

	def self.data_changed!
		Rails.cache.write(VERSION_KEY, SecureRandom.hex(8))
	end
end
