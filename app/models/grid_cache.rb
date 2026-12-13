# Grid data that takes long to build (the /master query, the bibliography and manuscript rows)
# is kept and reused until the data changes. Every request that can change data (anything but
# GET/HEAD, see ApplicationController) calls data_changed!, and entries also expire after
# 10 minutes in case data was changed outside the website (console, scripts). A deploy starts
# afresh, since entries are tied to the deployed revision.
#
# Each grid has one entry that is overwritten, so old versions don't pile up on disk.
module GridCache
	VERSION_KEY = "grid_cache/data_version"
	MAX_AGE = 10.minutes
	REVISION = begin
		File.read(Rails.root.join("REVISION")).strip
	rescue Errno::ENOENT
		"no-revision"
	end

	def self.fetch(name)
		version = Rails.cache.fetch(VERSION_KEY) { SecureRandom.hex(8) }
		key = "grid_cache/#{name}"
		entry = Rails.cache.read(key)
		return entry[:value] if entry.is_a?(Hash) && entry[:version] == version && entry[:revision] == REVISION

		value = yield.to_str
		Rails.cache.write(key, { version: version, revision: REVISION, value: value }, expires_in: MAX_AGE, compress: false)
		value
	end

	def self.data_changed!
		Rails.cache.write(VERSION_KEY, SecureRandom.hex(8))
	end
end
