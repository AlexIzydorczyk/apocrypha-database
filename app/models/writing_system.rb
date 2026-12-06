class WritingSystem < ApplicationRecord
	has_many :modern_sources
	has_many :texts
	has_many :locations

	# id of the "Latin" writing system; names in any other script are shown transliterated.
	# Comparing ids avoids loading each record's writing system just to check this.
	def self.latin_id
		Current.latin_writing_system_id ||= where(name: "Latin").pick(:id)
	end
end
