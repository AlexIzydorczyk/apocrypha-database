class SectionsController < ApplicationController
  before_action :set_section, only: %i[ show edit update destroy ]
  skip_before_action :authenticate_user!, only: %i[ index ]
  before_action :allow_for_editor, except: %i[ index show ]

 def index

    @grid_states = UserGridState.where(user_id: nil, record_type: "Section").order(:index)

    ugs = user_signed_in? && current_user.user_grid_states.exists?(record_type: "Section") ? current_user.user_grid_states.where(record_type: "Section").first : (UserGridState.exists?(record_type: "Section", is_default: true) ? UserGridState.where(record_type: "Section", is_default: true).first : nil)

    @initial_state = ugs.try(:state).try(:to_json).try(:html_safe)
    @initial_filter = ugs.try(:filters).try(:to_json).try(:html_safe)
    @initial_title = ugs.try(:state_name)

    master_sql = "

SELECT DISTINCT

sections.section_name AS section_name,
sections.index + 1 AS section_number, -- special
sections.pages_folios_incipit AS section_pages_folios_incipit,
sections.incipit_orig AS section_incipit_orig,
sections.incipit_translation AS section_incipit_orig_translation,
sections.incipit_orig_transliteration AS section_incipit_orig_transliteration,
sections.pages_folios_explicit AS section_pages_folios_explicit,
sections.explicit_orig AS section_explicit_orig,
sections.explicitorig_transliteration AS section_explicitorig_transliteration,
sections.explicit_translation AS section_explicit_translation,

texts.text_pages_folios_to AS text_text_pages_folios_to,
texts.decoration AS text_decoration,
texts.title_pages_folios_to AS text_title_pages_folios,
texts.manuscript_title_orig AS text_manuscript_title_orig,
texts.manuscript_title_orig_transliteration AS text_manuscript_title_orig_transliteration,
texts.manuscript_title_translation AS text_manuscript_title_translation,
texts.colophon_pages_folios_to AS text_colophon_pages_folios_to,
texts.colophon_orig AS text_colophon_orig,
texts.colophon_transliteration AS text_colophon_transliteration,
texts.colophon_translation AS text_colophon_translation,
texts.notes AS text_notes,
texts.version AS text_version,
texts.extent AS text_extent,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_AGG(DISTINCT text_language.language_name), NULL), ', ') AS text_language, -- special
texts.date_from AS text_date_from,
texts.date_to AS text_date_to,
CONCAT((CASE WHEN NOT(texts.date_exact) AND texts.specific_date != '' THEN 'ca. ' ELSE '' END), texts.specific_date) AS text_specific_date, -- special
texts.no_columns AS text_no_columns,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_AGG(DISTINCT CONCAT_WS(' ', nullif(trim(text_scribes.first_name_vernacular), ''), nullif(trim(text_scribes.middle_name_vernacular), ''), nullif(trim(text_scribes.prefix_vernacular), ''), nullif(trim(text_scribes.last_name_vernacular), ''), nullif(trim(text_scribes.suffix_vernacular), ''))), NULL), ', ') AS text_scribes, -- special
texts.script AS text_script,
texts.notes_on_scribe AS text_notes_on_scribe,

content_title.id,
contents.sequence_no AS content_sequence_no,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_AGG(DISTINCT CONCAT_WS(', ',
  nullif(trim(CONCAT_WS(' ',
    nullif(trim(content_author.first_name_vernacular), ''),
    nullif(trim(content_author.middle_name_vernacular), ''),
    nullif(trim(content_author.prefix_vernacular), ''),
    nullif(trim(content_author.last_name_vernacular), ''),
    nullif(trim(content_author.suffix_vernacular), '')
  )), ''),
  nullif(trim(content_title.title_orig), '')
)), NULL), ', ') AS content_item,
CASE WHEN content_title.apocryphon_id is null THEN 'Non apocryphal' ELSE 'Apocryphal' END AS content_apocryphal,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_AGG(DISTINCT main_eng_title.title_orig), NULL), ', ') AS apocryphon_main_english_title,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_AGG(DISTINCT other_eng_titles.title_orig), NULL), ', ') AS apocryphon_other_english_titles,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_AGG(DISTINCT main_latin_title.title_orig), NULL), ', ') AS apocryphon_main_latin_title,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_AGG(DISTINCT other_latin_titles.title_orig), NULL), ', ') AS apocryphon_other_latin_titles,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_CAT(ARRAY_AGG(DISTINCT main_eng_title.title_orig), ARRAY_AGG(DISTINCT other_eng_titles.title_orig)), NULL), ', ') AS apocryphon_all_english_titles,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_CAT(ARRAY_AGG(DISTINCT main_latin_title.title_orig), ARRAY_AGG(DISTINCT other_latin_titles.title_orig)), NULL), ', ') AS apocryphon_all_latin_titles,
apocrypha.e_clavis_link AS apocryphon_e_clavis_link,

booklets.booklet_no AS booklet_no,
booklets.pages_folios_from AS booklet_pages_folios_from,
booklets.pages_folios_to AS booklet_pages_folios_to,
booklets.date_from AS booklet_date_from,
booklets.date_to AS booklet_date_to,
CONCAT((CASE WHEN NOT(booklets.date_exact) AND booklets.specific_date != '' THEN 'ca. ' ELSE '' END), booklets.specific_date) AS booklet_specific_date, -- special
booklets.content_type AS booklet_content_type,

CONCAT('/manuscripts/', CAST(manuscripts.id AS varchar)) AS manuscript_show_link,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_AGG(DISTINCT coalesce(nullif(reproduction_urls.label, ''), reproduction_urls.url) || E'\t' || reproduction_urls.url), NULL), E'\n') AS manuscript_reproduction_online, -- one line per link: name, tab, address
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_AGG(DISTINCT coalesce(nullif(database_urls.label, ''), database_urls.url) || E'\t' || database_urls.url), NULL), E'\n') AS manuscript_urls,
manuscripts.census_no AS manuscript_census_no,
manuscripts.status AS manuscript_status,
CONCAT(nullif(trim(repository.name), ''), (CASE WHEN repository.name_alt != '' THEN CONCAT(' [', repository.name_alt, ']') ELSE '' END)) AS manuscript_institution_name,
repository.name_alt AS manuscript_institution_name_alternative,
repository_location.city AS manuscript_institution_city,
repository_location.city_alt AS manuscript_institution_city_alt,
CONCAT_WS(', ', nullif(trim(repository_location.city), ''), nullif(trim(repository_location.city_alt), '')) AS manuscript_institution_city_concat,
repository_location.region AS manuscript_institution_region,
repository_location.region_alt AS manuscript_institution_region_alt,
CONCAT_WS(', ', nullif(trim(repository_location.region), ''), nullif(trim(repository_location.region_alt), '')) AS manuscript_institution_region_concat,
repository_location.country AS manuscript_institution_country,
repository_location.diocese AS manuscript_institution_diocese,
repository_location.diocese_alt AS manuscript_institution_diocese_alt,
CONCAT_WS(', ', nullif(trim(repository_location.diocese), ''), nullif(trim(repository_location.diocese_alt), '')) AS manuscript_institution_diocese_concat,
manuscripts.shelfmark AS manuscript_shelfmark,
manuscripts.old_shelfmark AS manuscript_old_shelfmark,
manuscripts.material AS manuscript_material,
manuscripts.dimensions AS manuscript_dimensions,
CASE WHEN manuscripts.leaf_page_no = '' THEN '' ELSE CONCAT(manuscripts.leaf_page_no, (CASE WHEN manuscripts.is_folios THEN ' ff.' ELSE ' pp.' END)) END AS manuscript_leaf_page_no,
manuscripts.date_from AS manuscript_date_from,
manuscripts.date_to AS manuscript_date_to,
CONCAT((CASE WHEN NOT(manuscripts.date_exact) AND manuscripts.specific_date != '' THEN 'ca. ' ELSE '' END), manuscripts.specific_date) AS manuscript_specific_date, -- special
manuscripts.content_type AS manuscript_content_type,
manuscripts.notes AS manuscript_notes,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_AGG(DISTINCT manuscript_languages.language_name), NULL), ', ') AS manuscript_languages, -- special
CONCAT(manuscripts.census_no, (CASE WHEN manuscripts.census_no = '' THEN '' ELSE '. ' END), CONCAT_WS(', ',
  CONCAT((CASE WHEN manuscripts.status in ('lost', 'destroyed') THEN '*' ELSE '' END), repository_location.city),
  nullif(trim(repository_location.country), ''),
  CONCAT(nullif(trim(repository.name), ''), (CASE WHEN repository.name_alt != '' THEN CONCAT(' [', repository.name_alt, ']') ELSE '' END)),
  nullif(trim(manuscripts.shelfmark), '')
)) AS manuscript_identification,

genesis_institution.name AS genesis_institution_name,
genesis_institution.name_alt AS genesis_institution_name_alt,
CONCAT_WS(', ', nullif(trim(genesis_institution.name), ''), nullif(trim(genesis_institution.name_alt), '')) AS genesis_institution_name_concat,
genesis_religious_order.order_name AS genesis_religious_order_name,
genesis_religious_order.abbreviation AS genesis_religious_order_abbrev,
genesis_location.city AS genesis_location_city,
genesis_location.city_alt AS genesis_location_city_alt,
CONCAT_WS(', ', nullif(trim(genesis_location.city), ''), nullif(trim(genesis_location.city_alt), '')) AS genesis_location_city_concat,
genesis_location.region AS genesis_location_region,
genesis_location.region_alt AS genesis_location_region_alt,
CONCAT_WS(', ', nullif(trim(genesis_location.region), ''), nullif(trim(genesis_location.region_alt), '')) AS genesis_location_region_concat,
genesis_location.diocese AS genesis_location_diocese,
genesis_location.diocese_alt AS genesis_location_diocese_alt,
CONCAT_WS(', ', nullif(trim(genesis_location.diocese), ''), nullif(trim(genesis_location.diocese_alt), '')) AS genesis_location_diocese_concat,
genesis_location.country AS genesis_location_country,
CASE WHEN booklets.id is null THEN manuscripts.origin_notes ELSE booklets.origin_notes END AS genesis_origin_notes,
ARRAY_TO_STRING(ARRAY_REMOVE(ARRAY_AGG(DISTINCT CONCAT_WS('. ',
  nullif(trim(CONCAT_WS('; ',
    nullif(trim(CONCAT_WS(', ',
      nullif(trim(CONCAT_WS(' ',
        nullif(trim(CONCAT_WS(' ',
          nullif(trim(provenance_person.first_name_vernacular), ''),
          nullif(trim(provenance_person.middle_name_vernacular), ''),
          nullif(trim(provenance_person.prefix_vernacular), ''),
          nullif(trim(provenance_person.last_name_vernacular), ''),
          nullif(trim(provenance_person.suffix_vernacular), '')
        )), ''),
        CASE WHEN provenance_person.birth_date != '' AND provenance_person.death_date != '' THEN CONCAT('(', provenance_person.birth_date, ' - ', provenance_person.death_date, ')') ELSE null END
      )), ''),
    CONCAT(nullif(trim(provenance_institution.name), ''), (CASE WHEN provenance_institution.name_alt != '' THEN CONCAT('[', provenance_institution.name_alt, ']') ELSE null END)),
    nullif(trim(provenance_religious_order.order_name), '')
  )), ''),
  nullif(trim(CONCAT_WS(', ',
    nullif(trim(provenance_location.city), ''),
    (CASE WHEN provenance_location.diocese != '' THEN CONCAT('dioc. ', provenance_location.diocese) ELSE null END),
    nullif(trim(provenance_location.region), ''),
    nullif(trim(provenance_location.country), '')
    )), '')
  )), ''),
  provenance.provenance_notes
  )
), NULL), ' || ') AS ownerships,
CONCAT_WS('. ',
  nullif(trim(CONCAT_WS(', ',
    nullif(trim(genesis_institution.name), ''),
    nullif(trim(genesis_religious_order.order_name), ''),
    nullif(trim(genesis_location.city), ''),
    nullif(trim(genesis_location.diocese), ''),
    nullif(trim(genesis_location.region), ''),
    nullif(trim(genesis_location.country), '')
  )), ''),
  nullif(trim(CASE WHEN booklets.id is null THEN manuscripts.origin_notes ELSE booklets.origin_notes END), '')
) AS genesis_full_description,
-- appended after the 96 columns the rows are ordered by, so it doesn't change the order
apocrypha.apocryphon_no AS apocryphon_apocryphon_no
    
FROM manuscripts
                                                   
FULL JOIN booklets ON manuscripts.id = booklets.manuscript_id
LEFT JOIN contents ON contents.booklet_id = booklets.id OR contents.manuscript_id = manuscripts.id
FULL JOIN texts ON contents.id = texts.content_id
FULL JOIN sections ON texts.id = sections.text_id

LEFT JOIN language_references manuscript_language_references ON manuscript_language_references.record_type = 'Manuscript' AND manuscript_language_references.record_id = manuscripts.id
LEFT JOIN languages manuscript_languages ON manuscript_languages.id = manuscript_language_references.language_id
LEFT JOIN manuscript_urls reproduction_urls ON reproduction_urls.url_type = 'reproduction' AND manuscripts.id = reproduction_urls.manuscript_id
LEFT JOIN manuscript_urls database_urls ON database_urls.url_type = 'database' AND manuscripts.id = database_urls.manuscript_id
LEFT JOIN institutions repository ON manuscripts.institution_id = repository.id
LEFT JOIN locations repository_location ON repository.location_id = repository_location.id
LEFT JOIN institutions genesis_institution ON genesis_institution.id = (CASE WHEN booklets.id IS NULL THEN manuscripts.genesis_institution_id ELSE booklets.genesis_institution_id END)
LEFT JOIN religious_orders genesis_religious_order ON genesis_religious_order.id = (CASE WHEN booklets.id IS NULL THEN manuscripts.genesis_religious_order_id ELSE booklets.genesis_religious_order_id END)
LEFT JOIN locations genesis_location ON genesis_location.id = (CASE WHEN booklets.id IS NULL THEN manuscripts.genesis_location_id ELSE booklets.genesis_location_id END)
LEFT JOIN (
  -- each ownership keyed by what it belongs to, so it can be matched with a single equality (fast hash join)
  SELECT 'manuscript' AS owner_type, ownerships.manuscript_id AS owner_id, ownerships.* FROM ownerships WHERE ownerships.manuscript_id IS NOT NULL
  UNION ALL
  SELECT 'booklet' AS owner_type, ownerships.booklet_id AS owner_id, ownerships.* FROM ownerships WHERE ownerships.booklet_id IS NOT NULL
) provenance ON provenance.owner_type = (CASE WHEN booklets.id IS NULL THEN 'manuscript' ELSE 'booklet' END)
            AND provenance.owner_id = (CASE WHEN booklets.id IS NULL THEN manuscripts.id ELSE booklets.id END)
LEFT JOIN people provenance_person ON provenance.person_id = provenance_person.id
LEFT JOIN institutions provenance_institution ON provenance.institution_id = provenance_institution.id
LEFT JOIN religious_orders provenance_religious_order ON provenance.religious_order_id = provenance_religious_order.id
LEFT JOIN locations provenance_location ON provenance.location_id = provenance_location.id
LEFT JOIN people content_author ON contents.author_id = content_author.id
LEFT JOIN titles content_title ON contents.title_id = content_title.id
LEFT JOIN apocrypha ON content_title.apocryphon_id = apocrypha.id
LEFT JOIN titles main_eng_title ON main_eng_title.id = apocrypha.main_english_title_id
LEFT JOIN titles main_latin_title ON main_latin_title.id = apocrypha.main_latin_title_id
LEFT JOIN languages english ON english.language_name = 'English'
LEFT JOIN languages latin ON latin.language_name = 'Latin'
LEFT JOIN titles other_eng_titles ON apocrypha.id = other_eng_titles.apocryphon_id AND other_eng_titles.language_id = english.id AND other_eng_titles.id != main_eng_title.id
LEFT JOIN titles other_latin_titles ON apocrypha.id = other_latin_titles.apocryphon_id AND other_latin_titles.language_id = latin.id AND other_latin_titles.id != main_latin_title.id
LEFT JOIN language_references text_language_references ON text_language_references.record_type = 'Text' AND text_language_references.record_id = texts.id
LEFT JOIN languages text_language ON text_language.id = text_language_references.language_id
LEFT JOIN person_references text_scribe_references ON text_scribe_references.record_type = 'Text' AND text_scribe_references.reference_type = 'scribe' AND text_scribe_references.record_id = texts.id
LEFT JOIN people text_scribes ON text_scribes.id = text_scribe_references.person_id

GROUP BY
manuscripts.id,
booklets.id,
content_title.id,
texts.id,
contents.id,
sections.id,
apocrypha.id,
repository_location.id,
repository.id,
genesis_institution.id,
genesis_religious_order.id,
text_language.id,
genesis_location.id

-- Explicit row order: every output column in select-list order. This is the order PostgreSQL 12
-- produced implicitly when removing duplicates; newer versions may remove duplicates differently.
ORDER BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96
"
    # The query takes about 0.35 s; its result is reused until the data changes (GridCache).
    @grid_rows_json = GridCache.fetch("master") { ActiveRecord::Base.connection.select_value(master_grid_json_sql(master_sql)) }

  end

  def show
  end

  def new
    @section = Section.new
  end

  def edit
  end

  def create
    @section = Section.new(section_params)

    if @section.save
      ChangeLog.create(user_id: current_user.id, record_type: 'Section', record_id: @section.id, controller_name: 'section', action_name: 'create')
      redirect_url = @section.text.content.booklet.present? ? edit_manuscript_booklet_content_text_path(@section.text.content.booklet.manuscript, @section.text.content.booklet, @section.text.content, @section.text) : edit_manuscript_content_text_path(@section.text.content.manuscript, @section.text.content, @section.text)
      redirect_to redirect_url, notice: "Section was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @section.update(section_params)
      ChangeLog.create(user_id: current_user.id, record_type: 'Section', record_id: @section.id, controller_name: 'section', action_name: 'update')
      if request.xhr?
        render :json => {"status": "updated"}  
      else
        redirect_to sections_url, notice: "Section was successfully updated."
      end
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @section.destroy
    ChangeLog.create(user_id: current_user.id, record_type: 'Section', record_id: @section.id, controller_name: 'section', action_name: 'destroy')
    redirect_to sections_url, notice: "Section was successfully destroyed." unless request.xhr?
  end

  private
  # Columns of the master grid, grouped the way the grid's JavaScript expects:
  # grid field => [query column, how the value was written into the page].
  # :raw values may contain markup such as <i> and are passed through as-is;
  # :html values are HTML-escaped. Generated from the previous ERB template so the
  # grid receives exactly the same values as before.
  MASTER_GRID_FIELDS = {
    section: {
      section_name: ["section_name", :raw],
      section_number: ["section_number", :html],
      pages_folios_incipit: ["section_pages_folios_incipit", :raw],
      incipit_orig: ["section_incipit_orig", :raw],
      incipit_orig_transliteration: ["section_incipit_orig_transliteration", :raw],
      incipit_translation: ["section_incipit_orig_translation", :raw],
      pages_folios_explicit: ["section_pages_folios_explicit", :raw],
      explicit_orig: ["section_explicit_orig", :raw],
      explicitorig_transliteration: ["section_explicitorig_transliteration", :raw],
      explicit_translation: ["section_explicit_translation", :raw],
    },
    text: {
      text_pages_folios: ["text_text_pages_folios_to", :raw],
      decoration: ["text_decoration", :raw],
      title_folios_pages: ["text_title_pages_folios", :raw],
      manuscript_title_orig: ["text_manuscript_title_orig", :raw],
      manuscript_title_orig_transliteration: ["text_manuscript_title_orig_transliteration", :raw],
      manuscript_title_translation: ["text_manuscript_title_translation", :raw],
      pages_folios_colophon: ["text_colophon_pages_folios_to", :raw],
      colophon_orig: ["text_colophon_orig", :raw],
      colophon_transliteration: ["text_colophon_transliteration", :raw],
      colophon_translation: ["text_colophon_translation", :raw],
      notes: ["text_notes", :raw],
      version: ["text_version", :raw],
      extent: ["text_extent", :raw],
      languages: ["text_language", :raw],
      date_from: ["text_date_from", :raw],
      date_to: ["text_date_to", :raw],
      specific_date: ["text_specific_date", :html],
      no_columns: ["text_no_columns", :html],
      scribes: ["text_scribes", :raw],
      script: ["text_script", :raw],
      notes_on_scribe: ["text_notes_on_scribe", :raw],
    },
    content: {
      sequence_no: ["content_sequence_no", :html],
      content_item: ["content_item", :raw],
      apocryphal: ["content_apocryphal", :html],
    },
    apocryphon: {
      apocryphon_no: ["apocryphon_apocryphon_no", :html],
      main_english_title: ["apocryphon_main_english_title", :raw],
      other_english_titles: ["apocryphon_other_english_titles", :raw],
      main_latin_title: ["apocryphon_main_latin_title", :raw],
      other_latin_titles: ["apocryphon_other_latin_titles", :raw],
      all_english_titles: ["apocryphon_all_english_titles", :raw],
      all_latin_titles: ["apocryphon_all_latin_titles", :raw],
      e_clavis_link: ["apocryphon_e_clavis_link", :raw],
    },
    booklet: {
      booklet_no: ["booklet_no", :raw],
      pages_folios_from: ["booklet_pages_folios_from", :raw],
      pages_folios_to: ["booklet_pages_folios_to", :raw],
      date_from: ["booklet_date_from", :raw],
      date_to: ["booklet_date_to", :raw],
      specific_date: ["booklet_specific_date", :raw],
      content_type: ["booklet_content_type", :raw],
    },
    manuscript: {
      show_link: ["manuscript_show_link", :html],
      identifier: ["manuscript_reproduction_online", :html],
      reproduction_online: ["manuscript_reproduction_online", :raw],
      census_no: ["manuscript_census_no", :html],
      status: ["manuscript_status", :html],
      institution_name: ["manuscript_institution_name", :raw],
      institution_name_alternative: ["manuscript_institution_name_alternative", :html],
      institution_city: ["manuscript_institution_city", :raw],
      institution_city_alt: ["manuscript_institution_city_alt", :raw],
      institution_city_concat: ["manuscript_institution_city_concat", :raw],
      institution_region: ["manuscript_institution_region", :raw],
      institution_region_alt: ["manuscript_institution_region_alt", :raw],
      institution_region_concat: ["manuscript_institution_region_concat", :raw],
      institution_country: ["manuscript_institution_country", :raw],
      institution_diocese: ["manuscript_institution_diocese", :raw],
      institution_diocese_alt: ["manuscript_institution_diocese_alt", :raw],
      institution_diocese_concat: ["manuscript_institution_diocese_concat", :raw],
      shelfmark: ["manuscript_shelfmark", :html],
      old_shelfmark: ["manuscript_old_shelfmark", :html],
      material: ["manuscript_material", :html],
      dimensions: ["manuscript_dimensions", :html],
      leaf_page_no: ["manuscript_leaf_page_no", :html],
      date_from: ["manuscript_date_from", :html],
      date_to: ["manuscript_date_to", :html],
      specific_date: ["manuscript_specific_date", :html],
      content_type: ["manuscript_content_type", :raw],
      notes: ["manuscript_notes", :raw],
      languages: ["manuscript_languages", :raw],
      manuscript_urls: ["manuscript_urls", :raw],
      identification: ["manuscript_identification", :raw],
    },
    genesis: {
      institution_name: ["genesis_institution_name", :html],
      institution_name_alt: ["genesis_institution_name_alt", :html],
      institution_name_concat: ["genesis_institution_name_concat", :raw],
      religious_order_name: ["genesis_religious_order_name", :html],
      religious_order_abbrev: ["genesis_religious_order_abbrev", :html],
      city: ["genesis_location_city", :html],
      city_alt: ["genesis_location_city_alt", :html],
      city_concat: ["genesis_location_city_concat", :raw],
      region: ["genesis_location_region", :html],
      region_alt: ["genesis_location_region_alt", :html],
      region_concat: ["genesis_location_region_concat", :raw],
      country: ["genesis_location_country", :html],
      diocese: ["genesis_location_diocese", :html],
      diocese_alt: ["genesis_location_diocese_alt", :html],
      diocese_concat: ["genesis_location_diocese_concat", :raw],
      origin_notes: ["genesis_origin_notes", :raw],
      ownerships: ["ownerships", :raw],
      full_description: ["genesis_full_description", :raw],
    },
  }.freeze

    # The grid fields in row order, as [group, field] pairs. Rows are sent as plain
    # arrays of values and rebuilt into row[group][field] objects in the browser, so the
    # 96 field names are sent once instead of on every row (about 3.4x less data).
    MASTER_GRID_LAYOUT = MASTER_GRID_FIELDS.flat_map { |group, fields| fields.keys.map { |field| [group, field] } }.freeze

    # Builds the grid rows as one JSON array of arrays inside PostgreSQL, which is far
    # faster than building ~3,000 rows x 96 fields in Ruby or ERB. Every column named in
    # MASTER_GRID_FIELDS must exist in the master query. Values are escaped exactly as
    # the previous template did, and <, >, & and U+2028/U+2029 are escaped so the JSON
    # can sit safely inside a <script> tag.
    def master_grid_json_sql(query)
      conn = ActiveRecord::Base.connection
      values = MASTER_GRID_FIELDS.flat_map do |_group, fields|
        fields.map do |_field, (column, escaping)|
          c = "g.#{conn.quote_column_name(column)}::text"
          if escaping == :html
            "CASE WHEN #{c} ~ '[&<>\"'']' THEN replace(replace(replace(replace(replace(#{c}, '&', '&amp;'), '<', '&lt;'), '>', '&gt;'), '\"', '&quot;'), '''', '&#39;') ELSE coalesce(#{c}, '') END"
          else # :raw values used to sit in JS template literals, which turn \r\n into \n
            "CASE WHEN strpos(#{c}, E'\\r') > 0 THEN replace(replace(#{c}, E'\\r\\n', E'\\n'), E'\\r', E'\\n') ELSE coalesce(#{c}, '') END"
          end
        end
      end
      <<~SQL
        WITH grid AS (
          SELECT coalesce(json_agg(json_build_array(#{values.join(', ')}) ORDER BY ord), '[]')::text AS rows
          FROM (SELECT q.*, row_number() OVER () AS ord FROM (#{query}) q) g
        )
        SELECT CASE WHEN strpos(rows, U&'\\2028') > 0 OR strpos(rows, U&'\\2029') > 0
                    THEN replace(replace(replace(replace(replace(rows, '<', '\\u003c'), '>', '\\u003e'), '&', '\\u0026'), U&'\\2028', '\\u2028'), U&'\\2029', '\\u2029')
                    ELSE replace(replace(replace(rows, '<', '\\u003c'), '>', '\\u003e'), '&', '\\u0026') END
        FROM grid
      SQL
    end

    def set_section
      @section = Section.find(params[:id])
    end

    def section_params
      params.require(:section).permit(:text_id, :section_name, :pages_folios_incipit, :incipit_orig, :incipit_orig_transliteration, :incipit_translation, :pages_folios_explicit, :explicit_orig, :explicitorig_transliteration, :explicit_translation)
    end
end
