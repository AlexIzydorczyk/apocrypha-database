class Apocryphon < ApplicationRecord
	has_many :languages, as: :record
	has_many :titles, dependent: :destroy
	has_many :language_references, as: :record, dependent: :destroy
  	has_many :languages, through: :language_references, as: :record

	before_destroy :destroy_children
  
	def display_name 
		title = self.main_latin_title_id.present? ? self.main_lat_title : self.main_eng_title
		title.present? ? title : self.apocryphon_no
	end

	def main_eng_title
		Title.find(self.main_english_title_id).title_orig if self.main_english_title_id.present?
	end
	
	def main_lat_title
		Title.find(self.main_latin_title_id).title_orig if self.main_latin_title_id.present?
	end

	def destroy_children
		self.titles.destroy_all
	end

	def languages_list
		titles = Title.where(apocryphon_id: self.id).map(&:id)
    contents = Content.where(title_id: titles).map(&:id)
    texts = Text.where(content_id: contents).map(&:id)
    langRef = LanguageReference.where(record_type: 'Text').where(record_id: texts).map(&:language_id)
    list_of_languages = Language.where(id: langRef).map(&:language_name).join(', ')
    list_of_languages
	end

	# display_name for many apocrypha at once ({ id => name }), with one query for the main titles.
	def self.display_names(apocrypha)
		texts = Title.where(id: apocrypha.flat_map { |a| [a.main_english_title_id, a.main_latin_title_id] }.compact).pluck(:id, :title_orig).to_h
		apocrypha.to_h do |a|
			title = a.main_latin_title_id.present? ? texts[a.main_latin_title_id] : (texts[a.main_english_title_id] if a.main_english_title_id.present?)
			[a.id, title.present? ? title : a.apocryphon_no]
		end
	end

	# languages_list for many apocrypha at once ({ id => "Latin, Greek" }); the grid used to
	# run five queries per apocryphon. Languages are listed in the same order as before.
	def self.languages_lists(ids)
		pairs = Title.where(apocryphon_id: ids)
			.joins("INNER JOIN contents ON contents.title_id = titles.id INNER JOIN texts ON texts.content_id = contents.id INNER JOIN language_references ON language_references.record_type = 'Text' AND language_references.record_id = texts.id")
			.distinct.pluck("titles.apocryphon_id", "language_references.language_id")
		language_ids = pairs.group_by(&:first).transform_values { |ps| ps.map(&:last) }
		languages = Language.all.to_a
		ids.index_with { |id| languages.select { |l| language_ids.fetch(id, []).include?(l.id) }.map(&:language_name).join(', ') }
	end

end
