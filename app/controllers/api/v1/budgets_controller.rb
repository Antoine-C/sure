# frozen_string_literal: true

class Api::V1::BudgetsController < Api::V1::BaseController
  include Pagy::Backend

  before_action :ensure_read_scope, only: %i[index show]
  before_action :ensure_write_scope, only: %i[create update]
  before_action :set_budget, only: %i[show update]

  def index
    budgets_query = apply_filters(budgets_scope).order(start_date: :desc)
    @per_page = safe_per_page_param

    @pagy, @budgets = pagy(
      budgets_query,
      page: safe_page_param,
      limit: @per_page
    )

    render :index
  end

  def show
    render :show
  end

  def create
    family = current_resource_owner.family
    start_date = date_param(:start_date)
    return render_invalid("start_date is required (YYYY-MM-DD)") unless start_date
    return render_invalid("start_date is outside the range budgets can cover") unless Budget.budget_date_valid?(start_date, family: family)

    end_date = budget_params[:end_date].present? ? date_param(:end_date) : Budget.default_end_for(start_date)
    return render_invalid("end_date must be YYYY-MM-DD") unless end_date

    @budget = family.budgets.new(currency: family.currency)

    Budget.transaction do
      # change_period! refuses a second budget starting in the same month
      @budget.change_period!(start_date: start_date, end_date: end_date)
      @budget.sync_budget_categories
      @budget.update!(amount_params)
    end

    render :show, status: :created
  rescue ActiveRecord::RecordInvalid => e
    render_invalid(e.record.errors.full_messages.to_sentence)
  rescue ArgumentError => e
    render_invalid(e.message)
  end

  def update
    Budget.transaction do
      if budget_params[:start_date].present? || budget_params[:end_date].present?
        start_date = budget_params[:start_date].present? ? date_param(:start_date) : @budget.start_date
        end_date = budget_params[:end_date].present? ? date_param(:end_date) : @budget.end_date
        raise ArgumentError, "dates must be YYYY-MM-DD" unless start_date && end_date

        @budget.change_period!(start_date: start_date, end_date: end_date)
      end

      @budget.update!(amount_params)
    end

    @budget = budgets_scope.find(@budget.id)
    render :show
  rescue ActiveRecord::RecordInvalid => e
    render_invalid(e.record.errors.full_messages.to_sentence)
  rescue ArgumentError => e
    render_invalid(e.message)
  end

  private

    def set_budget
      raise ActiveRecord::RecordNotFound unless valid_uuid?(params[:id])

      @budget = budgets_scope.find(params[:id])
    end

    def ensure_read_scope
      authorize_scope!(:read)
    end

    def ensure_write_scope
      authorize_scope!(:write)
    end

    def budget_params
      params.require(:budget).permit(:start_date, :end_date, :budgeted_spending, :expected_income)
    end

    def amount_params
      %i[budgeted_spending expected_income].each_with_object({}) do |key, amounts|
        next unless budget_params.key?(key)

        amount = BigDecimal(budget_params[key].to_s, exception: false)
        raise ArgumentError, "#{key} must be a positive number or zero" unless amount&.finite? && !amount.negative?

        amounts[key] = amount
      end
    end

    def date_param(key)
      Date.iso8601(budget_params[key].to_s)
    rescue Date::Error
      nil
    end

    def render_invalid(message)
      render_json({ error: "validation_failed", message: message }, status: :unprocessable_entity)
    end

    def apply_filters(query)
      query = query.where("budgets.start_date >= ?", parse_date_param(:start_date)) if params[:start_date].present?
      query = query.where("budgets.end_date <= ?", parse_date_param(:end_date)) if params[:end_date].present?
      query
    end

    def budgets_scope
      current_resource_owner.family.budgets.includes(budget_categories: :category)
    end
end
