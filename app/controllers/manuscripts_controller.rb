class ManuscriptsController < ApplicationController
  before_action :set_manuscript, only: %i[ show edit update destroy ]
  skip_before_action :authenticate_user!, only: %i[ index show ]
  before_action :allow_for_editor, only: %i[ edit update destroy create ]

  def index
    # Preload only what the grid displays (it used to also load every booklet,
    # content, ownership, source and booklist section, then throw them away).
    @manuscripts = Manuscript.all.includes({ institution: [:location, :writing_system] }, :genesis_location, :genesis_institution, :genesis_religious_order, :correspondents, :transcribers, :compilers, :languages)
    @initial_state = current_user&.user_grid_states&.find_by(record_type: "Manuscript").try(:state).try(:to_json).try(:html_safe)
    @initial_filter = current_user&.user_grid_states&.find_by(record_type: "Manuscript").try(:filters).try(:to_json).try(:html_safe)
  end

  def show
    if request.xhr?
      render json: {manuscript: @manuscript.attributes.merge({
        scribe_id: @manuscript.scribes.map(&:id),
        correspondent_id: @manuscript.correspondents.map(&:id),
        transcriber_id: @manuscript.transcribers.map(&:id),
        compiler_id: @manuscript.compilers.map(&:id),
      })}
    end
  end

  def new
    @manuscript = Manuscript.new
    @languages = Language.all
    @language_references = @manuscript.language_references.build
    @content_types = Manuscript.where.not(content_type: "").pluck(:content_type)
  end

  def edit
    @languages = Language.all
    @language_references = @manuscript.language_references.build
    @content_types = Manuscript.where.not(content_type: "").pluck(:content_type)
    @modern_sources = ModernSource.left_outer_joins([:authors, :institution]).alphabetical_order("people.last_name_vernacular", "institutions.name", "people.first_name_vernacular", "modern_sources.publication_title_orig", "modern_sources.title_orig").all.uniq
    @scribe_reference = @manuscript.scribe_references.build
    @blank_url = @manuscript.manuscript_urls.build
    @manuscript_urls = @manuscript.database_urls
    @reproduction_urls = @manuscript.reproduction_urls
    @manuscript_urls = @manuscript_urls + @blank_url if @manuscript_urls.blank?
    @reproduction_urls = @reproduction_urls + @blank_url if @reproduction_urls.blank?
  end

  def create
    @manuscript = Manuscript.new(manuscript_params)
    build_language_references_for params[:language_reference][:id] if params[:language_reference].present?

    if @manuscript.save
      ChangeLog.create(user_id: current_user.id, record_type: 'Manuscript', record_id: @manuscript.id, controller_name: 'manuscript', action_name: 'create')
      # render :json => { new_url: manuscript_path(@manuscript) }
      redirect_to edit_manuscript_path(@manuscript)
    else
      render :new, status: :unprocessable_entity
    end
  end

  def create_from_booklist
    @manuscript = Manuscript.new(manuscript_params)
    build_language_references_for params[:language_reference][:id] if params[:language_reference].present?

    if @manuscript.save
      ChangeLog.create(user_id: current_user.id, record_type: 'Manuscript', record_id: @manuscript.id, controller_name: 'manuscript', action_name: 'create')
      booklist_reference = BooklistReference.create(record: @manuscript, booklist_section_id: params[:booklist_section_id])
      redirect_to edit_manuscript_path(@manuscript, old_path: params[:from])
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update

    if params[:language_reference].present?
      new_set = params[:language_reference][:id].filter{ |id| id.present? }.map{ |id| id.to_i }
      LanguageReference.where(record: @manuscript, language_id: @manuscript.languages.ids - new_set).destroy_all
      build_language_references_for new_set - @manuscript.languages.ids
    end

    if params[:correspondent_reference].present?
      new_set = params[:correspondent_reference][:id].filter{ |id| id.present? }.map{ |id| id.to_i }
      PersonReference.where(record: @manuscript, person_id: @manuscript.correspondents.ids - new_set, reference_type: "correspondent").destroy_all
      build_scribe_references_for((new_set - @manuscript.correspondents.ids), "correspondent")
    elsif params[:in_grid].blank?
      @manuscript.correspondent_references.destroy_all
    end

    if params[:transcriber_reference].present?
      new_set = params[:transcriber_reference][:id].filter{ |id| id.present? }.map{ |id| id.to_i }
      PersonReference.where(record: @manuscript, person_id: @manuscript.transcribers.ids - new_set, reference_type: "transcriber").destroy_all
      build_scribe_references_for((new_set - @manuscript.transcribers.ids), "transcriber")
    elsif params[:in_grid].blank?
      @manuscript.transcriber_references.destroy_all
    end

    if params[:compiler_reference].present?
      new_set = params[:compiler_reference][:id].filter{ |id| id.present? }.map{ |id| id.to_i }
      PersonReference.where(record: @manuscript, person_id: @manuscript.compilers.ids - new_set, reference_type: "compiler").destroy_all
      build_scribe_references_for((new_set - @manuscript.compilers.ids), "compiler")
    elsif params[:in_grid].blank?
      @manuscript.compiler_references.destroy_all
    end

    if params[:person_reference].present?
      new_set = params[:person_reference][:id].filter{ |id| id.present? }.map{ |id| id.to_i }
      PersonReference.where(record: @manuscript, person_id: @manuscript.scribes.ids - new_set, reference_type: "scribe").destroy_all
      build_scribe_references_for((new_set - @manuscript.scribes.ids), "scribe")
    elsif params[:in_grid].blank?
      @manuscript.scribe_references.destroy_all
    end

    if (params[:manuscript].present? && params[:manuscript][:scribe_id].present?) || params[:manuscript][:scribe_present].present?
      array = params[:manuscript][:scribe_id].class == Array ? params[:manuscript][:scribe_id] : [params[:manuscript][:scribe_id]]
      new_set = array.filter{ |id| id.present? }.map{ |id| id.to_i }
      PersonReference.where(record: @manuscript, person_id: @manuscript.scribes.ids - new_set).destroy_all
      build_scribe_references_for new_set - @manuscript.scribes.ids, 'scribe'
    end

    if (params[:manuscript].present? && params[:manuscript][:correspondent_id].present?) || params[:manuscript][:correspondent_present].present?
      array = params[:manuscript][:correspondent_id].class == Array ? params[:manuscript][:correspondent_id] : [params[:manuscript][:correspondent_id]]
      new_set = array.filter{ |id| id.present? }.map{ |id| id.to_i }
      PersonReference.where(record: @manuscript, person_id: @manuscript.correspondents.ids - new_set).destroy_all
      build_scribe_references_for new_set - @manuscript.correspondents.ids, 'correspondent'
    end

    if (params[:manuscript].present? && params[:manuscript][:transcriber_id].present?) || params[:manuscript][:transcriber_present].present?
      array = params[:manuscript][:transcriber_id].class == Array ? params[:manuscript][:transcriber_id] : [params[:manuscript][:transcriber_id]]
      new_set = array.filter{ |id| id.present? }.map{ |id| id.to_i }
      PersonReference.where(record: @manuscript, person_id: @manuscript.transcribers.ids - new_set).destroy_all
      build_scribe_references_for new_set - @manuscript.transcribers.ids, 'transcriber'
    end

    if (params[:manuscript].present? && params[:manuscript][:compiler_id].present?) || params[:manuscript][:compiler_present].present?
      array = params[:manuscript][:compiler_id].class == Array ? params[:manuscript][:compiler_id] : [params[:manuscript][:compiler_id]]
      new_set = array.filter{ |id| id.present? }.map{ |id| id.to_i }
      PersonReference.where(record: @manuscript, person_id: @manuscript.compilers.ids - new_set).destroy_all
      build_scribe_references_for new_set - @manuscript.compilers.ids, 'compiler'
    end
    
    save_links(params[:manuscript_urls], params[:manuscript_url_labels], "database") if params[:manuscript_urls].present?
    save_links(params[:reproduction_urls], params[:reproduction_url_labels], "reproduction") if params[:reproduction_urls].present?

    if @manuscript.update(manuscript_params)
      ChangeLog.create(user_id: current_user.id, record_type: 'Manuscript', record_id: @manuscript.id, controller_name: 'manuscript', action_name: 'update')
      if request.xhr?
        render :json => { id: @manuscript.id }
      else
        if params[:old_path].present?
          redirect_to params[:old_path], notice: "Manuscript was successfully updated."
        else
          redirect_to manuscripts_url, notice: "Manuscript was successfully updated."
        end
      end
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @manuscript.destroy
    ChangeLog.create(user_id: current_user.id, record_type: 'Manuscript', record_id: @manuscript.id, controller_name: 'manuscript', action_name: 'destroy')
    redirect_to manuscripts_url, notice: "Manuscript was successfully destroyed."
  end

  def revert_known_composition
    manuscript = Manuscript.find(params[:manuscript_id])
    manuscript.booklets.each do |b|
      b.ownerships.each do |o|
        o.update(booklet_id: nil, manuscript_id: manuscript.id)
      end
      b.contents.each do |c|
        c.update(booklet_id: nil, manuscript_id: manuscript.id)
      end
      b.ownerships.reload
      b.contents.reload
      b.destroy
    end
    manuscript.update(known_booklet_composition: false)
    if request.xhr?
      render :json => { id: manuscript.id }
    end
  end

  def set_known_composition
    manuscript = Manuscript.find(params[:manuscript_id])
    booklet = manuscript.booklets.create
    booklet_id = booklet.id
    manuscript.ownerships.update_all(booklet_id: booklet_id, manuscript_id: nil)
    manuscript.contents.update_all(booklet_id: booklet_id, manuscript_id: nil)
    booklet.update(genesis_institution_id: manuscript.genesis_institution_id, genesis_religious_order_id: manuscript.genesis_religious_order_id, genesis_location_id: manuscript.genesis_location_id, origin_notes: manuscript.origin_notes)
    manuscript.update(known_booklet_composition: true, genesis_institution_id: nil, genesis_religious_order_id: nil, genesis_location_id: nil, origin_notes: '')
    if request.xhr?
      render :json => { id: manuscript.id }
    end
  end

  private
    # The edit form's rows of links of one kind ("database" or "reproduction"): web addresses
    # with the names on their buttons, in the form's order. Rows without an address are dropped;
    # a link left without a name gets its site's name (ManuscriptUrl#before_save).
    def save_links(urls, labels, url_type)
      labels = Array(labels)
      rows = Array(urls).each_with_index.filter_map { |url, i| [url, labels[i].to_s.strip] if url.present? }
      existing = ManuscriptUrl.where(manuscript_id: @manuscript.id, url_type: url_type).to_a
      existing.reject { |link| rows.any? { |url, _| url == link.url } }.each(&:destroy)
      rows.each_with_index do |(url, label), position|
        link = existing.find { |l| l.url == url } || ManuscriptUrl.new(manuscript_id: @manuscript.id, url_type: url_type, url: url)
        link.label = label
        link.index = position
        link.save if link.changed?
      end
    end


  def set_manuscript
    @manuscript = Manuscript.find(params[:id])
  end

  def manuscript_params
    params.require(:manuscript).permit(:identifier, :census_no, :status, :institution_id, :shelfmark, :old_shelfmark, :material, :dimensions, :leaf_page_no, :date_from, :date_to, :content_type, :notes, :known_booklet_composition, :is_folios, :specific_date, :date_exact, :genesis_institution_id, :genesis_religious_order_id, :genesis_location_id, :origin_notes, :reproduction_online, languages_attributes: [:id])
  end

  def build_language_references_for ids
    ids.each do |id|
      if id.present?
        @manuscript.language_references.build(language_id: id)
      end
    end
  end

  def build_scribe_references_for ids, reference_type=""
    ids.each do |id|
      if id.present?
        @manuscript.person_references.build(person_id: id, reference_type: reference_type)
      end
    end
  end

end
