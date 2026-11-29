class RecurringTransactionsController < ApplicationController
  layout "settings"

  def index
    @family = Current.family
    @recurring_templates = @family.recurring_templates.includes(:category).ordered.to_a
    @categories = @family.categories.alphabetically_by_hierarchy
  end

  def update_templates
    RecurringTemplate.replace_for!(Current.family, recurring_template_rows)

    redirect_to recurring_transactions_path, notice: t("recurring_transactions.templates_saved")
  rescue ActiveRecord::RecordInvalid => e
    redirect_to recurring_transactions_path, alert: e.record.errors.full_messages.to_sentence
  end

  def update_settings
    Current.family.update!(recurring_settings_params)

    respond_to do |format|
      format.html do
        flash[:notice] = t("recurring_transactions.settings_updated")
        redirect_to recurring_transactions_path
      end
    end
  end

  def identify
    count = RecurringTransaction.identify_patterns_for!(Current.family)

    respond_to do |format|
      format.html do
        flash[:notice] = t("recurring_transactions.identified", count: count)
        redirect_to recurring_transactions_path
      end
    end
  end

  def cleanup
    count = RecurringTransaction.cleanup_stale_for(Current.family)

    respond_to do |format|
      format.html do
        flash[:notice] = t("recurring_transactions.cleaned_up", count: count)
        redirect_to recurring_transactions_path
      end
    end
  end

  def toggle_status
    @recurring_transaction = Current.family.recurring_transactions.accessible_by(Current.user).find(params[:id])

    if @recurring_transaction.active?
      @recurring_transaction.mark_inactive!
      message = t("recurring_transactions.marked_inactive")
    else
      @recurring_transaction.mark_active!
      message = t("recurring_transactions.marked_active")
    end

    respond_to do |format|
      format.html do
        flash[:notice] = message
        redirect_to recurring_transactions_path
      end
    end
  end

  def destroy
    @recurring_transaction = Current.family.recurring_transactions.accessible_by(Current.user).find(params[:id])
    @recurring_transaction.destroy!

    flash[:notice] = t("recurring_transactions.deleted")
    redirect_to recurring_transactions_path
  end

  private
    def recurring_template_rows
      params.fetch(:recurring_templates, []).map { |row| row.permit(:name, :amount, :category_id) }
    end

    def recurring_settings_params
      { recurring_transactions_disabled: params[:recurring_transactions_disabled] == "true" }
    end
end
