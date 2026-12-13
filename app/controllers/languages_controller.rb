class LanguagesController < ApplicationController
  before_action :set_language, only: %i[ show edit update destroy ]
  # skip_before_action :authenticate_user!, only: %i[ index ]
  before_action :allow_for_editor, only: %i[ index edit update destroy create ]

  def index
    @languages = Language.all
    @language_usage = Language.usage
    @initial_state = current_user.user_grid_states.find_by(record_type: "Language").try(:state).try(:to_json).try(:html_safe)
    @initial_filter = current_user.user_grid_states.find_by(record_type: "Language").try(:filters).try(:to_json).try(:html_safe)
  end

  def show
  end

  def new
    @language = Language.new
  end

  def edit
  end

  def create
    @language = Language.create(language_params)
    ChangeLog.create(user_id: current_user.id, record_type: 'Language', record_id: @language.id, controller_name: 'language', action_name: 'create')
    
    if params[:record_class].present?
      if params[:record_class] == "Manuscript"
        LanguageReference.create(record: Manuscript.find(params[:record_id]), language: @language)
      elsif params[:record_class] == "Booklist"
        Booklist.find(params[:record_id]).update(language: @language)
      end
    end
    if request.xhr?
      render json: {id: @language.id}
    end
    # if @language.save
    #   # redirect_to languages_url, notice: "Language was successfully created."
    # else
    #   render :new, status: :unprocessable_entity
    # end
  end

  def update
    if @language.update(language_params)
      ChangeLog.create(user_id: current_user.id, record_type: 'Language', record_id: @language.id, controller_name: 'language', action_name: 'update')
      if request.xhr?
        render :json => {id: @language.id}  
      else
        redirect_to return_path || languages_url, notice: "Language saved."
      end
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # A language that records still use isn't deleted (the database would refuse anyway): the
  # editor is told where it is used instead.
  def destroy
    used_in = @language.usage_text
    if used_in.present?
      return redirect_to languages_url, alert: "#{@language.language_name} was not deleted: it is used in #{used_in}."
    end
    @language.destroy
    ChangeLog.create(user_id: current_user.id, record_type: 'Language', record_id: @language.id, controller_name: 'language', action_name: 'destroy')
    redirect_to languages_url, notice: "#{@language.language_name} deleted."
  rescue ActiveRecord::InvalidForeignKey
    redirect_to languages_url, alert: "#{@language.language_name} was not deleted: it is still used somewhere in the database."
  end

  private
    def set_language
      @language = Language.find(params[:id])
    end

    def language_params
      params.require(:language).permit(:language_name, :requires_transliteration)
    end
end
