# A log of what Claude asks the database through /mcp. See McpRequest.
class CreateMcpRequests < ActiveRecord::Migration[7.0]
  def change
    create_table :mcp_requests do |t|
      t.datetime :created_at, null: false
      t.string :action, null: false
      t.text :question
      t.text :query
      t.integer :rows_returned
      t.bigint :rows_total
      t.text :error
      t.integer :duration_ms
      t.integer :response_characters
      t.string :client_name
      t.string :client_version
      t.string :protocol_version
      t.string :user_agent
      t.string :ip_address
      t.jsonb :details, default: {}, null: false
    end
  end
end
