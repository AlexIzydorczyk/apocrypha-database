# Editor menu → "Database map": an interactive diagram of the tables and how they connect,
# read from the live database (see DatabaseMap).
class DatabaseMapController < ApplicationController
  before_action :allow_for_editor

  def show
    @map = DatabaseMap.data
  end
end
