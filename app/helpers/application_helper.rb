module ApplicationHelper
	# Long option lists shared by many dialogs on one page. The manuscript and booklist edit pages
	# render a dialog per content, provenance and bibliography entry, each with the same lists
	# (every title, person, institution, ...). Each list is built once per page; every dialog then
	# marks its own selection with with_selected_option.
	def shared_options(key, &block)
		@_shared_options ||= {}
		@_shared_options.fetch(key) { @_shared_options[key] = capture(&block).to_str }
	end

	# The shared `html` options with the one for `value` selected, written exactly as the original
	# markup wrote it: Rails' option helpers (style :rails, `selected="selected"` before value) or
	# the hand-written ERB lists (style :erb, `<option value="1" selected>`).
	def with_selected_option(html, value, style: :rails)
		v = ERB::Util.html_escape(value.to_s)
		if style == :rails
			# Rails compares as strings, so "" selects an option whose value is "" (nil selects nothing)
			html = html.gsub(%(<option value="#{v}">), %(<option selected="selected" value="#{v}">)) unless value.nil?
		elsif !v.empty?
			html = html.gsub(%(<option value="#{v}" >), %(<option value="#{v}" selected>))
		end
		html.html_safe
	end

	# The optional libraries a page uses, judged from its body, which is already rendered when the
	# layout writes the <head>. Pages without grids, dialogs or edit forms (home, about, sign-in)
	# then skip about 0.9 MB of scripts. A library is loaded if any of its markers appears.
	PAGE_LIBRARIES = {
		ag_grid: ["agGrid.", "ag-theme"],
		vue: ["new Vue", "Vue."],
		tom_select: ["TomSelect", "tomselect"],
		jquery_ui: [".sortable(", ".datepicker(", ".autocomplete(", ".dialog(", "$.ui"],
		trix: ["trix-editor"],
		jquery_form: ["ajaxSubmit", "ajaxForm", "saveForm(", "saveAllForms(", "saveBeforeModalForms(", "createModalListeners(", "autosave"],
	}.freeze

	def page_libraries(body)
		@_page_libraries ||= begin
			# Grid rows are one very long line (up to 2.5 MB) and never call a library, so skip them.
			code = body.to_s.each_line.reject { |line| line.bytesize > 100_000 }.join
			PAGE_LIBRARIES.select { |_, markers| markers.any? { |m| code.include?(m) } }.keys
		end
	end

	# Our own copy of AG Grid, which a deploy puts in place (lib/capistrano/tasks/ag_grid.rake), or
	# the CDN's where it is missing, as on a developer's computer.
	AG_GRID_SOURCE = if Rails.root.join("vendor/javascript/ag-grid-enterprise.min.js").exist?
		"ag-grid-enterprise.min"
	else
		"https://cdn.jsdelivr.net/npm/ag-grid-enterprise@29.3.5/dist/ag-grid-enterprise.min.js"
	end

	def ag_grid_source
		AG_GRID_SOURCE
	end

	# A JavaScript string literal for a value written into a <script> block. Quotes, backslashes,
	# backticks, ${ and </script> in the value stay part of the string instead of ending it.
	def js_string(value)
		ERB::Util.json_escape(value.to_s.to_json).html_safe
	end

	# Grid rows for a <script> block: JSON with <, >, & and line separators escaped, so no value
	# can end the script or break the JavaScript around it. (The json gem's native generator is
	# several times faster than ActiveSupport's to_json for thousands of rows.)
	def grid_json(rows)
		ERB::Util.json_escape(JSON.generate(rows)).html_safe
	end

	# A grid cell's text exactly as a quoted `"<%= value %>"` produced it in the old JavaScript rows:
	# HTML-escaped, unless the value was marked html_safe (raw HTML). Returns a plain String, which
	# is cheaper to build and to encode than an html_safe buffer.
	def grid_text(value)
		value.html_safe? ? String.new(value.to_s) : ERB::Util.unwrapped_html_escape(value)
	end

	# The value an unquoted `<%= value %>` produced in the grids' old hand-written JavaScript rows:
	# the number, boolean or JSON it printed. nil stays nil; other text stays text.
	def grid_literal(value)
		return value if value.nil? || value.is_a?(Numeric) || value == true || value == false
		text = ERB::Util.html_escape(value).to_str
		JSON.parse(text)
	rescue JSON::ParserError
		text
	end

	# Friendly names for a kind of record ("Bibliography" / "bibliography item", "Places" / "place"),
	# the same ones the Database map uses; Rails' own names otherwise.
	def record_kind(model)
		label, singular = DatabaseMap::TABLES[model.table_name]
		{ plural: label || model.model_name.human.pluralize, singular: singular || model.model_name.human.downcase }
	end

	# A readable name for one record (for page titles, breadcrumbs and linked records).
	def record_name(record)
		return "" if record.nil?
		%i[display_name full_name name title_orig language_name order_name city_region_country email url].each do |method|
			next unless record.respond_to?(method)
			value = (record.public_send(method) rescue nil)
			return strip_tags(value.to_s).squish if value.present?
		end
		"#{record_kind(record.class)[:singular].upcase_first} #{record.id}"
	end

	def english_id
		@_english_language_id ||= Language.find_or_create_by(language_name: 'English', requires_transliteration: false).id
	end

	def latin_id
		@_latin_language_id ||= Language.find_or_create_by(language_name: 'Latin', requires_transliteration: false).id
	end

	def latin_writing_system_id
		@_latin_writing_system_id ||= WritingSystem.find_or_create_by(name: "Latin").id
	end

	def sort_hash_keys obj, keys
		new_keys = obj.keys.sort_by{ |k|
			keys.include?(k) ? keys.index(k) : keys.length
		}
		sorted = new_keys.each_with_object({}) { |k,h|
			h[k] = obj[k]
		}
		sorted
	end

	def format_date date
		date.strftime("%-d %B, %Y")
	end

	def page_title
		if action_name == "edit" || action_name == "show"
			if controller_name == "manuscripts"
				Manuscript.find(params[:id]).display_name
			elsif controller_name == "booklets"
				b = Booklet.find(params[:id])
				"Booklet " + b.booklet_no + ' - ' + b.manuscript.display_name
			elsif controller_name == "texts"
				strip_tags(Text.find(params[:id]).content.display_name)
			elsif controller_name == "apocrypha"
				strip_tags(Apocryphon.find(params[:id]).display_name)
			elsif controller_name == "modern_sources"
				strip_tags(ModernSource.find(params[:id]).display_name_html_safe)
			elsif controller_name == "booklists"
				strip_tags(Booklist.find(params[:id]).display_name)
			else
				controller_name.humanize
			end
		elsif action_name == "index"
			controller_name == 'application' ? 'Home' : controller_name.humanize.gsub("Modern sources", "Bibliography") + ' Grid'
		else
			controller_name.humanize
		end
	end
end
