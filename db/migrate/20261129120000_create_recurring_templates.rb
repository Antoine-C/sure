class CreateRecurringTemplates < ActiveRecord::Migration[7.2]
  def change
    create_table :recurring_templates, id: :uuid do |t|
      t.references :family, null: false, foreign_key: true, type: :uuid
      t.references :category, foreign_key: { on_delete: :nullify }, type: :uuid
      t.string :name
      t.decimal :amount, precision: 19, scale: 4, null: false
      t.string :currency, null: false
      t.integer :position, null: false, default: 0

      t.timestamps
    end
  end
end
