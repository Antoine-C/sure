class Transactions::RecurringApplicationsController < ApplicationController
  def new
    @recurring_templates = recurring_templates
    @accounts = writable_accounts
    @default_account_id = default_account_id
  end

  def create
    account = writable_accounts.find { |a| a.id == params.dig(:recurring_application, :account_id) }
    templates = recurring_templates

    if account.nil? || templates.empty?
      redirect_back_or_to transactions_path, alert: t(".invalid")
      return
    end

    date = parse_date(params.dig(:recurring_application, :date)) || Date.current
    entries = RecurringTemplate.apply_all!(templates, account: account, date: date)

    redirect_back_or_to transactions_path, notice: t(".created", count: entries.size)
  end

  private
    def recurring_templates
      Current.family.recurring_templates.includes(:category).ordered.to_a
    end

    # Manual, active accounts the user can add transactions to.
    def writable_accounts
      @writable_accounts ||= accessible_accounts.manual.active.alphabetically.to_a.select do |account|
        account.permission_for(Current.user).in?([ :owner, :full_control ])
      end
    end

    def default_account_id
      default = Current.user.default_account_for_transactions
      return default.id if default && writable_accounts.include?(default)

      writable_accounts.first.id if writable_accounts.one?
    end

    def parse_date(value)
      Date.iso8601(value.to_s)
    rescue Date::Error
      nil
    end
end
