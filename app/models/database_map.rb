# Data for the editor "Database map" page, read from the live database every time it changes:
# tables, columns, foreign keys (plus `<name>_id` columns that clearly point at a table), and the
# link tables that use record_type / record_id, whose targets and roles come from the data.
#
# The constants below only add plain-language names, descriptions, groups and wording. A table
# that isn't listed still appears (under "Other") with a name made from its table name.
class DatabaseMap
  GROUPS = {
    manuscripts:   { label: "Manuscripts", color: "#4E79A7" },
    apocrypha:     { label: "Apocrypha & titles", color: "#E15759" },
    booklists:     { label: "Booklists", color: "#F28E2B" },
    provenance:    { label: "Provenance", color: "#9C755F" },
    people_places: { label: "People, places & institutions", color: "#59A14F" },
    languages:     { label: "Languages & scripts", color: "#2F9C95" },
    bibliography:  { label: "Bibliography", color: "#B07AA1" },
    system:        { label: "Website & accounts", color: "#7F7F7F" },
    other:         { label: "Other", color: "#C9A227" },
  }.freeze

  # table => [label, singular, group, description, grid (route helper), kind]
  # kind: :entity (a kind of record), :link (connects two kinds of record), :system (runs the site)
  TABLES = {
    "manuscripts" => ["Manuscripts", "manuscript", :manuscripts, "A manuscript (surviving, lost or destroyed): where it is kept, where it was made, and its physical description.", :manuscripts_path, :entity],
    "booklets" => ["Booklets", "booklet", :manuscripts, "A physically separate part of a manuscript, used when the manuscript's make-up from booklets is known.", :booklets_path, :entity],
    "contents" => ["Contents", "content item", :manuscripts, "One item in a manuscript or booklet: a work, with its title and author.", :contents_path, :entity],
    "texts" => ["Texts", "text", :manuscripts, "A content item as it appears on the page: folios, the title as written, colophon, scribe and date.", :texts_path, :entity],
    "sections" => ["Text sections", "text section", :manuscripts, "A section of a text with its incipit and explicit. These rows make up the “Apocrypha in manuscripts” grid.", :sections_path, :entity],
    "manuscript_urls" => ["Manuscript web links", "manuscript web link", :manuscripts, "A web link for a manuscript: an online reproduction or a database entry.", nil, :entity],
    "text_urls" => ["Text web links", "text web link", :manuscripts, "A web link for a text.", :text_urls_path, :entity],
    "apocrypha" => ["Apocrypha", "apocryphon", :apocrypha, "An apocryphal or parabiblical work, with its reference numbers (CANT, BHL, BHG, e-Clavis).", :apocrypha_path, :entity],
    "titles" => ["Titles", "title", :apocrypha, "A title of a work in one language. The titles of an apocryphon belong to it.", :titles_path, :entity],
    "booklists" => ["Booklists", "booklist", :booklists, "A historical list of books (library catalogue, will, donation, …) with its owner, place and date.", :booklists_path, :entity],
    "booklist_sections" => ["Booklist excerpts", "booklist excerpt", :booklists, "An entry or excerpt from a booklist. These rows make up the “Apocrypha in booklists” grid.", :booklist_sections_path, :entity],
    "ownerships" => ["Provenance entries", "provenance entry", :provenance, "A former owner of a manuscript or booklet (a person, institution, religious order and/or place), with dates.", :ownerships_path, :entity],
    "people" => ["People", "person", :people_places, "A person: an author, scribe, owner, or someone involved in a modern publication.", :people_path, :entity],
    "institutions" => ["Institutions", "institution", :people_places, "A library, archive, monastery or other institution.", :institutions_path, :entity],
    "locations" => ["Places", "place", :people_places, "A place: city, diocese, region and country.", :locations_path, :entity],
    "religious_orders" => ["Religious orders", "religious order", :people_places, "A religious order, such as the Benedictines or Cistercians.", :religious_orders_path, :entity],
    "languages" => ["Languages", "language", :languages, "A language.", :languages_path, :entity],
    "writing_systems" => ["Writing systems", "writing system", :languages, "A script (Latin, Greek, Cyrillic, …). It decides which names also need a transliteration.", :writing_systems_path, :entity],
    "modern_sources" => ["Bibliography", "bibliography item", :bibliography, "A modern publication: an edition, catalogue, article or website.", :modern_sources_path, :entity],
    "source_urls" => ["Bibliography web links", "bibliography web link", :bibliography, "A web link for a bibliography item.", :source_urls_path, :entity],
    "person_references" => ["Person links", "person link", :people_places, "Links a person to a manuscript, booklet, text or bibliography item in a role (author, scribe, …).", :person_references_path, :link],
    "language_references" => ["Language links", "language link", :languages, "Links a language to a manuscript, text or apocryphon.", :language_references_path, :link],
    "modern_source_references" => ["Bibliography citations", "bibliography citation", :bibliography, "Links a bibliography item to a manuscript, text or apocryphon it discusses.", :modern_source_references_path, :link],
    "booklist_references" => ["Booklist mentions", "booklist mention", :booklists, "Links a booklist excerpt to an apocryphon it mentions.", nil, :link],
    "manuscript_booklists" => ["Manuscript–booklist links", "manuscript–booklist link", :booklists, "Links a manuscript to a booklist that mentions it.", nil, :link],
    "institutional_affiliations" => ["Institution–order links", "institution–order link", :people_places, "Links an institution to a religious order.", :institutional_affiliations_path, :link],
    "users" => ["User accounts", "user account", :system, "People who can sign in to edit the site.", :users_path, :system],
    "change_logs" => ["Change log", "change", :system, "Every change an editor makes: who changed which record, and when.", :change_logs_path, :system],
    "user_grid_states" => ["Saved grid views", "saved grid view", :system, "Saved column and filter set-ups for the grids (View options and personal grid configurations).", nil, :system],
    "mcp_requests" => ["Queries from Claude", "query from Claude", :system, "A log of the questions Claude asked the database, and how long each took.", nil, :system],
  }.freeze

  # How a link reads in sentences. :part = "each X belongs to one Y / a Y can have many X";
  # a string = a role: "each X can have one <role>: a Y / a Y can be the <role> of many X".
  ROLES = {
    "booklets.manuscript_id" => :part, "contents.booklet_id" => :part, "contents.manuscript_id" => :part,
    "texts.content_id" => :part, "sections.text_id" => :part, "titles.apocryphon_id" => :part,
    "booklist_sections.booklist_id" => :part, "manuscript_urls.manuscript_id" => :part, "text_urls.text_id" => :part,
    "source_urls.modern_source_id" => :part, "ownerships.manuscript_id" => :part, "ownerships.booklet_id" => :part,
    "user_grid_states.user_id" => :part,
    "apocrypha.content_id" => "content item it was created from",
    "apocrypha.main_english_title_id" => "main English title", "apocrypha.main_latin_title_id" => "main Latin title",
    "manuscripts.institution_id" => "repository (where it is kept)",
    "manuscripts.genesis_location_id" => "place of origin", "booklets.genesis_location_id" => "place of origin",
    "manuscripts.genesis_institution_id" => "institution of origin", "booklets.genesis_institution_id" => "institution of origin",
    "manuscripts.genesis_religious_order_id" => "religious order of origin", "booklets.genesis_religious_order_id" => "religious order of origin",
    "contents.title_id" => "title", "contents.author_id" => "author",
    "texts.transcriber_id" => "transcriber", "texts.writing_system_id" => "writing system",
    "texts.colophon_language_id" => "colophon language", "texts.manuscript_title_language_id" => "language of the title as written",
    "sections.incipit_language_id" => "incipit language", "sections.explicit_language_id" => "explicit language",
    "titles.language_id" => "language",
    "booklists.library_owner_id" => "library owner", "booklists.scribe_id" => "scribe", "booklists.institution_id" => "owning institution",
    "booklists.location_id" => "place", "booklists.religious_order_id" => "religious order", "booklists.language_id" => "language",
    "booklists.title_language_id" => "language of its title",
    "booklist_sections.manuscript_id" => "surviving manuscript", "booklist_sections.modern_source_id" => "bibliography source",
    "booklist_sections.heading_language_id" => "heading language", "booklist_sections.relevant_text_language_id" => "excerpt language",
    "ownerships.person_id" => "owner (person)", "ownerships.institution_id" => "owner (institution)",
    "ownerships.religious_order_id" => "owner (religious order)", "ownerships.location_id" => "place",
    "institutions.location_id" => "place", "institutions.religious_order_id" => "religious order",
    "institutions.writing_system_id" => "writing system of its name", "people.writing_system_id" => "writing system of the name",
    "locations.city_writing_system_id" => "writing system of the city name",
    "locations.diocese_writing_system_id" => "writing system of the diocese name",
    "locations.region_writing_system_id" => "writing system of the region name",
    "modern_sources.institution_id" => "institution", "modern_sources.publication_location_id" => "place of publication",
    "modern_sources.writing_system_id" => "writing system", "modern_sources.title_language_id" => "title language",
    "modern_sources.publication_title_language_id" => "publication title language",
    "modern_sources.volume_title_language_id" => "volume title language", "modern_sources.part_title_language_id" => "part title language",
    "modern_sources.series_title_language_id" => "series title language",
    "change_logs.user_id" => "author",
  }.freeze

  # Link tables drawn as a direct connection between the records they join (with "Show link tables"
  # off). %{a}/%{b} = plural names, %{n} = number of links, %{roles} = roles found in the data.
  LINK_WORDING = {
    "person_references" => { label: "%{roles}", noun: "link", sentence: "%{A} can be linked to %{b} as %{roles}." },
    "language_references" => { label: "languages", noun: "link", sentence: "%{B} can have several languages (%{count})." },
    "modern_source_references" => { label: "cited for", noun: "citation", sentence: "Bibliography items can be cited for %{b} (%{count})." },
    "booklist_references" => { label: "mentions", noun: "mention", sentence: "%{A} can mention %{b} (%{count})." },
    "manuscript_booklists" => { label: "mentioned in", noun: "link", sentence: "A manuscript can be linked to the booklists that mention it (%{count})." },
    "institutional_affiliations" => { label: "affiliated with", noun: "link", sentence: "An institution can be affiliated with several religious orders (%{count})." },
  }.freeze

  TECHNICAL_COLUMNS = %w[id created_at updated_at].freeze
  TYPE_WORDS = { string: "text", text: "long text", integer: "number", bigint: "number", float: "number", decimal: "number",
                 boolean: "yes / no", date: "date", datetime: "date and time", json: "structured data", jsonb: "structured data" }.freeze

  # Rebuilt every 10 minutes, after migrations, and whenever this file changes.
  CODE_VERSION = Digest::MD5.file(__FILE__).hexdigest[0, 10]

  def self.data
    version = ActiveRecord::Base.connection.migration_context.current_version
    Rails.cache.fetch(["database_map", CODE_VERSION, version], expires_in: 10.minutes) { new.build }
  end

  def build
    @conn = ActiveRecord::Base.connection
    @tables = @conn.tables.sort - %w[schema_migrations ar_internal_metadata] - @conn.tables.grep(/\Aactive_storage_/)
    @models = ApplicationRecord.descendants.index_by(&:name) # filled by eager loading in production
    links = @tables.flat_map { |t| table_links(t) }
    counts = count_rows(links)
    tables = @tables.map { |t| table_entry(t, links, counts) }
    relations = links.flat_map { |l| relation_entries(l, counts) } + collapsed_relations(links, counts)
    { groups: GROUPS.map { |id, g| g.merge(id: id) }, tables: tables, relations: relations }
  end

  private

  def info(table)
    label, singular, group, description, grid, kind = TABLES[table]
    label ||= table.humanize
    singular ||= label.singularize.downcase
    { label: label, singular: singular, plural: singular.pluralize, group: group || :other,
      description: description || "", grid: grid, kind: kind || :entity }
  end

  # "a place", "an institution", "a user account"
  def an(word)
    vowel = word.match?(/\A[aeio]/i) || (word.match?(/\Au/i) && !word.match?(/\Au(s|ni)/i))
    "#{vowel ? 'an' : 'a'} #{word}"
  end

  def how_many(n, noun)
    n.zero? ? "none recorded yet" : "#{num(n)} #{noun.pluralize(n)}"
  end

  def num(n)
    ActiveSupport::NumberHelper.number_to_delimited(n)
  end

  # Each link: { table:, column:, to: (table), kind: :fk | :implied | :poly, type_column: }
  def table_links(table)
    columns = @conn.columns(table).map(&:name)
    fks = @conn.foreign_keys(table).map { |fk| { table: table, column: fk.column, to: fk.to_table, kind: :fk } }
    taken = fks.map { |l| l[:column] }
    implied = columns.grep(/_id\z/).reject { |c| taken.include?(c) || polymorphic_id?(columns, c) }.filter_map do |c|
      to = c.delete_suffix("_id").pluralize
      { table: table, column: c, to: to, kind: :implied } if @tables.include?(to)
    end
    poly = columns.grep(/_type\z/).filter_map do |type_col|
      id_col = type_col.sub(/_type\z/, "_id")
      { table: table, column: id_col, type_column: type_col, kind: :poly } if columns.include?(id_col)
    end
    fks + implied + poly
  end

  def polymorphic_id?(columns, column)
    columns.include?(column.sub(/_id\z/, "_type"))
  end

  # Row counts, filled-in counts for each link column, and per-type counts for record_type links.
  def count_rows(links)
    counts = {}
    @tables.each do |t|
      cols = links.select { |l| l[:table] == t && l[:kind] != :poly }.map { |l| l[:column] }.uniq
      select = ["count(*)"] + cols.map { |c| "count(#{@conn.quote_column_name(c)})" }
      row = @conn.select_rows("SELECT #{select.join(', ')} FROM #{@conn.quote_table_name(t)}").first
      counts[t] = row.first.to_i
      cols.each_with_index { |c, i| counts["#{t}.#{c}"] = row[i + 1].to_i }
    end
    links.select { |l| l[:kind] == :poly }.each do |l|
      t = @conn.quote_table_name(l[:table])
      type = @conn.quote_column_name(l[:type_column])
      role = @conn.columns(l[:table]).map(&:name).include?("reference_type") ? "reference_type" : nil
      sql = "SELECT #{type}, #{role || 'NULL'}, count(*) FROM #{t} WHERE #{type} IS NOT NULL GROUP BY 1, 2 ORDER BY 1, 2"
      l[:targets] = @conn.select_rows(sql).each_with_object({}) do |(model, ref, n), h|
        target = table_for_model(model) or next
        (h[target] ||= { count: 0, roles: {} })[:count] += n.to_i
        h[target][:roles][ref] = n.to_i if ref.present?
      end
    end
    counts
  end

  def table_for_model(name)
    model = @models[name] || name.safe_constantize
    model.table_name if model.respond_to?(:table_name) && @tables.include?(model.table_name)
  end

  def table_entry(table, links, counts)
    i = info(table)
    own = links.select { |l| l[:table] == table }
    columns = @conn.columns(table).map do |c|
      link = own.find { |l| l[:column] == c.name || l[:type_column] == c.name }
      technical = TECHNICAL_COLUMNS.include?(c.name) || link&.dig(:kind) == :poly
      { name: c.name, label: column_label(c.name), type: TYPE_WORDS[c.type] || c.type.to_s,
        link_to: (link[:to] if link && link[:kind] != :poly), technical: technical }
    end
    note = nil
    if (poly = own.find { |l| l[:kind] == :poly }) && poly[:targets].present?
      note = "Points to: #{poly[:targets].keys.map { |t| info(t)[:label].downcase }.to_sentence}."
    end
    { id: table, label: i[:label], singular: i[:singular], group: i[:group], kind: i[:kind], description: i[:description],
      note: note, grid: i[:grid], count: counts[table], columns: columns }
  end

  def column_label(name)
    name.sub(/\Agenesis_/, "origin ").sub(/_id\z/, "").tr("_", " ").sub(/\Aorig\b/, "original").humanize
  end

  # One entry per link column. Link-table columns only show with "Show link tables" on
  # (mode "detailed"); between two ordinary tables they always show (mode "both").
  def relation_entries(link, counts)
    from = info(link[:table])
    if link[:kind] == :poly
      return [] if from[:kind] == :system # the change log points at every kind of record
      return (link[:targets] || {}).map do |target, t|
        to = info(target)
        { id: "#{link[:table]}.#{link[:column]}->#{target}", source: link[:table], target: target, mode: "detailed",
          label: "#{num(t[:count])} links", count: t[:count],
          forward: "#{an(from[:singular]).upcase_first} can point to #{an(to[:singular])} (#{num(t[:count])} do).",
          reverse: "#{to[:plural].upcase_first} can have #{from[:plural]} (#{num(t[:count])})." }
      end
    end
    to = info(link[:to])
    key = "#{link[:table]}.#{link[:column]}"
    role = ROLES[key] || (from[:kind] == :link ? :part : column_label(link[:column]).downcase)
    filled, total = counts[key], counts[link[:table]]
    have = if filled == total then "All #{num(total)} have one."
           elsif filled.zero? then "None of the #{num(total)} has one yet."
           else "#{num(filled)} of #{num(total)} have one."
           end
    in_all = filled.zero? ? "(none recorded yet)" : "(#{num(filled)} in all)"
    if role == :part
      forward = "Each #{from[:singular]} belongs to one #{to[:singular]}."
      reverse = "#{an(to[:singular]).upcase_first} can have many #{from[:plural]} #{in_all}."
      label = "belongs to"
    else
      forward = "Each #{from[:singular]} can have one #{role}: #{an(to[:singular])}. #{have}"
      reverse = "#{an(to[:singular]).upcase_first} can be the #{role} of many #{from[:plural]} #{in_all}."
      label = role
    end
    [{ id: key, source: link[:table], target: link[:to], mode: from[:kind] == :link ? "detailed" : "both",
       label: label, count: filled, forward: forward, reverse: reverse }]
  end

  # With "Show link tables" off, each link table becomes direct connections between what it joins.
  def collapsed_relations(links, counts)
    links.group_by { |l| l[:table] }.flat_map do |table, own|
      next [] unless info(table)[:kind] == :link
      wording = LINK_WORDING[table] || { label: "linked", noun: "link", sentence: "%{A} and %{b} can be linked (%{count})." }
      fks = own.select { |l| l[:kind] != :poly }
      poly = own.find { |l| l[:kind] == :poly }
      pairs = if poly && fks.size == 1
        (poly[:targets] || {}).map { |target, t| [fks.first[:to], target, t[:count], t[:roles]] }
      elsif !poly && fks.size == 2
        [[fks[0][:to], fks[1][:to], counts[table], {}]]
      else
        []
      end
      pairs.map do |a, b, n, roles|
        role_text = roles.sort_by { |_, c| -c }.map { |r, c| "#{r.to_s.humanize(capitalize: false)} (#{num(c)})" }.to_sentence
        role_words = roles.keys.map { |r| r.to_s.humanize(capitalize: false) }.join(", ")
        vars = { A: info(a)[:plural].upcase_first, a: info(a)[:plural], B: info(b)[:plural].upcase_first, b: info(b)[:plural],
                 count: how_many(n, wording[:noun]), roles: role_text }
        { id: "#{table}:#{a}-#{b}", source: a, target: b, mode: "simple", via: table,
          label: format(wording[:label], roles: role_words.presence || "linked"), count: n,
          forward: format(wording[:sentence], vars), reverse: format(wording[:sentence], vars) }
      end
    end
  end
end
