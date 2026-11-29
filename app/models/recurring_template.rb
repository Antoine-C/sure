# A simple, user-defined recurring expense (e.g. rent, phone bill) that can be
# added to an account in one click from the transactions screen.
class RecurringTemplate < ApplicationRecord
  include Monetizable

  belongs_to :family
  belongs_to :category, optional: true

  monetize :amount

  validates :amount, numericality: { greater_than: 0 }
  validates :currency, presence: true
  validates :name, length: { maximum: 255 }
  validate :category_belongs_to_family

  scope :ordered, -> { order(:position, :created_at) }

  class << self
    # Replaces the family's templates with the given rows. Rows without an
    # amount are ignored so empty boxes can be submitted safely.
    def replace_for!(family, rows)
      transaction do
        family.recurring_templates.delete_all

        Array(rows).filter_map { |row| row.to_h.symbolize_keys }
                   .reject { |row| row[:amount].blank? }
                   .each_with_index do |row, index|
          family.recurring_templates.create!(
            name: row[:name].to_s.strip.presence,
            amount: row[:amount],
            category_id: row[:category_id].presence,
            currency: family.currency,
            position: index
          )
        end
      end
    end

    # Creates one expense per template on the given account and date.
    def apply_all!(templates, account:, date:)
      entries = transaction do
        templates.map do |template|
          account.entries.create!(
            name: template.display_name,
            date: date,
            amount: template.amount,
            currency: template.currency,
            entryable: Transaction.new(category: template.category)
          )
        end
      end

      entries.each do |entry|
        entry.lock_saved_attributes!
        entry.mark_user_modified!
      end
      account.sync_later(window_start_date: date) if entries.any?

      entries
    end
  end

  def display_name
    name.presence || category&.name || I18n.t("recurring_templates.default_name")
  end

  private
    def category_belongs_to_family
      return if category.nil? || category.family_id == family_id

      errors.add(:category, :invalid)
    end
end
