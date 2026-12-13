class Language < ApplicationRecord
	has_many :titles
	has_many :booklists
	has_many :institutions
	has_many :modern_sources

	# Every column that points at a language, grouped by what the Languages grid calls those
	# records. (The manuscripts', texts' and apocrypha's language lists are in language_references.)
	USES = [
		["titles", "titles", "language_id"],
		["texts", "texts", "manuscript_title_language_id"],
		["texts", "texts", "colophon_language_id"],
		["sections", "sections", "incipit_language_id"],
		["sections", "sections", "explicit_language_id"],
		["booklists", "booklists", "language_id"],
		["booklists", "booklists", "title_language_id"],
		["booklist entries", "booklist_sections", "heading_language_id"],
		["booklist entries", "booklist_sections", "relevant_text_language_id"],
		["bibliography items", "modern_sources", "title_language_id"],
		["bibliography items", "modern_sources", "publication_title_language_id"],
		["bibliography items", "modern_sources", "volume_title_language_id"],
		["bibliography items", "modern_sources", "part_title_language_id"],
		["bibliography items", "modern_sources", "series_title_language_id"],
	].freeze
	USE_ORDER = ["manuscripts", "texts", "sections", "apocrypha", "titles", "booklists", "booklist entries", "bibliography items"].freeze

	# How many records use each language: { language_id => { "titles" => 12, "texts" => 3 } }
	def self.usage
		parts = USES.map do |kind, table, column|
			"SELECT '#{kind}' AS kind, id AS record_id, #{column} AS language_id FROM #{table} WHERE #{column} IS NOT NULL"
		end
		parts << "SELECT CASE record_type WHEN 'Manuscript' THEN 'manuscripts' WHEN 'Text' THEN 'texts' " \
		         "WHEN 'Apocryphon' THEN 'apocrypha' ELSE lower(record_type) END, record_id, language_id FROM language_references"
		rows = connection.select_rows(
			"SELECT language_id, kind, count(DISTINCT record_id) FROM (#{parts.join(' UNION ALL ')}) uses GROUP BY 1, 2"
		)
		rows.each_with_object({}) { |(id, kind, count), usage| (usage[id.to_i] ||= {})[kind] = count.to_i }
	end

	# "3 manuscripts, 1 title" ("" when nothing uses the language)
	def self.usage_text(counts)
		(counts || {}).sort_by { |kind, _| USE_ORDER.index(kind) || USE_ORDER.size }
			.map { |kind, count| "#{count} #{count == 1 ? kind.singularize : kind}" }.join(", ")
	end

	def usage_text
		self.class.usage_text(self.class.usage[id])
	end
end
