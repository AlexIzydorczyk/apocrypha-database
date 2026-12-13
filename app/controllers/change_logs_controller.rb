class ChangeLogsController < ApplicationController
  LATEST = 2000
  before_action :set_change_log, only: %i[ show edit update destroy ]
  before_action :allow_for_admin

  def index
    # Grid rows from plain columns, escaped exactly like the previous ERB rows; rendering
    # ~19,500 rows through ERB took about a second.
    emails = User.pluck(:id, :email).to_h
    escape = ->(value) { ERB::Util.html_escape(value.to_s).to_str }
    # The latest LATEST changes unless ?all=1: all ~20,000 made a 3 MB page.
    @total = ChangeLog.count
    @showing_all = params[:all].present? || @total <= LATEST
    scope = @showing_all ? ChangeLog.all : ChangeLog.where(id: ChangeLog.order(id: :desc).limit(LATEST).select(:id))
    @grid_rows = scope.order(:id).pluck(:id, :user_id, :controller_name, :action_name, :record_id, :additional_info, :created_at).map do |id, user_id, controller_name, action_name, record_id, additional_info, created_at|
      { id: id, user_id: escape.(emails.fetch(user_id)), controller_name: escape.(controller_name), action_name: escape.(action_name),
        record_id: escape.(record_id), additional_info: escape.(additional_info), date: escape.(created_at) }
    end
  end

  def show
  end

  def new
    @change_log = ChangeLog.new
  end

  def edit
  end

  def create
    @change_log = ChangeLog.new(change_log_params)

    if @change_log.save
      redirect_to change_logs_url, notice: "Change log was successfully created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @change_log.update(change_log_params)
      if request.xhr?
        render :json => {"status": "updated"}  
      else
        redirect_to change_logs_url, notice: "Change log was successfully updated."
      end
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @change_log.destroy
    redirect_to change_logs_url, notice: "Change log was successfully destroyed."
  end

  private
    def set_change_log
      @change_log = ChangeLog.find(params[:id])
    end

    def change_log_params
      params.require(:change_log).permit(:user_id, :controller_name, :action_name, :record_id, :additional_info)
    end
end
