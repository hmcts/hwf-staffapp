# frozen_string_literal: true

# rubocop:disable Metrics/ClassLength
module Views
  module Reports
    # Power BI New Export - Unified export with three modes
    #
    # Usage from Rails console:
    #   export = Views::Reports::PowerBiNewExport.new('2025-01-01', '2026-01-31', verbose: true)
    #   export.export1  # processed only (by decision_date)
    #   export.export2  # all states with date_received, includes unlinked online applications (by date_received)
    #   export.export3  # waiting_for_evidence and waiting_for_part_payment only (by date_received)
    #
    class PowerBiNewExport
      include BenefitCheckColumns

      require 'csv'
      require 'zip'

      attr_reader :zipfile_path

      # Column order for this export. Labels come from the single source of
      # truth (ColumnLabels), so spellings match every other export.
      HEADER_KEYS = [
        :id, :reference, :status, :office, :jurisdiction, :fee,
        :estimated_amount_to_pay, :estimated_cost, :application_type, :form,
        :refund, :pre_evidence_income, :post_evidence_income, :income_period,
        :married, :pension_age, :decision, :failed_on_savings,
        :final_amount_to_pay, :departmental_cost, :source, :benefits_granted,
        :passed_on_reopening_benefits, :evidence_checked, :savings_and_investments, :pp_outcome,
        :low_income_declared, :date_received, :decision_date, :date_paid,
        :application_processed_date, :manual_evidence_processed_date,
        :date_submitted_online, :statement_signed_by, :db_evidence_check_type,
        :db_income_check_type, :hmrc_total_income, :evidence_check_outcome,
        :evidence_check_type, :hmrc_response, :hmrc_errors, :complete_processing,
        :additional_income, :income_processed, :hmrc_request_date_range,
        :benefit_checker_response, :benefit_checker_errors, :date_of_death,
        :benefit_type, :benefit_status, :take_home_pay
      ].freeze

      HEADERS = ColumnLabels.for(HEADER_KEYS).freeze

      # HEADER_KEYS without the six DWP benefit check columns while the DWP check is switched off
      def header_keys
        benefit_check_columns? ? HEADER_KEYS : HEADER_KEYS - BENEFIT_CHECK_KEYS
      end

      def headers
        ColumnLabels.for(header_keys)
      end

      EXCLUDED_OFFICES = "('Digital', 'HMCTS HQ Team')"

      # Rows read from the database cursor at a time
      FETCH_SIZE = 5000

      def initialize(start_date, end_date, verbose: false)
        @date_from = parse_date(start_date)
        @date_to = parse_date(end_date).end_of_day
        @verbose = verbose
      end

      # Export 1: Processed applications only (by decision_date)
      def export1
        reset_export_options
        @export_type = :processed
        @date_field = 'applications.decision_date'
        @state_filter = "= #{Application.states[:processed]}"
        @filter_description = "processed only"
        run_export('export1')
      end

      # Export 2: All applications (by date_received) - no state filter
      # Requires date_received to be present, includes unlinked online applications
      def export2
        reset_export_options
        @export_type = :all
        @date_field = 'details.date_received'
        @state_filter = nil
        @require_date_received = true
        @include_online_applications = true
        @filter_description = "all states with date_received"
        run_export('export2')
      end

      # Export 3: Waiting for evidence and waiting for part payment only (by date_received)
      def export3
        reset_export_options
        @export_type = :waiting_only
        @date_field = 'details.date_received'
        waiting_states = [
          Application.states[:waiting_for_evidence],
          Application.states[:waiting_for_part_payment]
        ].join(', ')
        @state_filter = "IN (#{waiting_states})"
        @filter_description = "waiting_for_evidence and waiting_for_part_payment only"
        run_export('export3')
      end

      # Export 2 variant pulled on created_at (instead of date_received) across
      # all states. Same fields and online-application union as export2, but the
      # date filter - on both applications and unlinked online applications -
      # uses created_at. Used by Views::Reports::PowerBiExport2.
      def export2_by_created_at
        reset_export_options
        @export_type = :all
        @date_field = 'applications.created_at'
        @online_date_field = 'oa2.created_at'
        @state_filter = nil
        @include_online_applications = true
        @filter_description = "all states by created_at"
        run_export('export2')
      end

      def total_count
        @total_count ||= 0
      end

      private

      def reset_export_options
        @export_type = nil
        @date_field = nil
        @online_date_field = 'oa2.date_received'
        @state_filter = nil
        @require_date_received = false
        @include_online_applications = false
        @filter_description = nil
      end

      def run_export(export_name)
        setup_file_paths(export_name)
        log "Starting #{export_name} for #{@date_from.to_date} to #{@date_to.to_date}..."
        log "Filtering: #{@filter_description}"
        start_time = Time.current

        generate_csv
        zip_file

        log "Export completed in #{(Time.current - start_time).round(2)} seconds"
        log "Output: #{@zipfile_path}"
        @zipfile_path.to_s
      end

      def setup_file_paths(export_name)
        timestamp = Time.current.strftime('%Y%m%d_%H%M%S')
        # random suffix: parallel runs in the same second shared one file - see CHANGELOG.md
        @csv_file_name = "power_bi_#{export_name}_#{timestamp}_#{SecureRandom.hex(4)}.csv"
        @csv_file_path = Rails.root.join('tmp', @csv_file_name)
        @zipfile_path = Rails.root.join('tmp', "#{@csv_file_name}.zip")
      end

      def parse_date(date_input)
        case date_input
        when Hash
          DateTime.parse(date_input.values.join('/')).utc
        when String
          DateTime.parse(date_input).utc
        when Date, DateTime, Time
          date_input.to_datetime.utc
        else
          raise ArgumentError, "Invalid date format: #{date_input.class}"
        end
      end

      # rubocop:disable Metrics/MethodLength
      def generate_csv
        log "Generating CSV..."
        row_count = 0

        File.open(@csv_file_path, 'w') do |file|
          file.write(CSV.generate_line(headers))

          fetch_data_in_batches do |rows|
            rows.each do |row|
              file.write(CSV.generate_line(build_csv_row(row)))
              row_count += 1
            end
            log "  Processed #{row_count} records..." if (row_count % 10_000).zero?
          end
        end

        @total_count = row_count
        log "  Total records: #{row_count}"
      end
      # rubocop:enable Metrics/MethodLength

      # One query read through a cursor, not LIMIT/OFFSET pages - see CHANGELOG.md
      def fetch_data_in_batches
        connection = ActiveRecord::Base.connection

        connection.transaction do
          connection.execute("DECLARE power_bi_rows NO SCROLL CURSOR FOR #{build_sql_query}")

          loop do
            rows = connection.exec_query("FETCH #{FETCH_SIZE} FROM power_bi_rows").to_a
            break if rows.empty?

            yield rows.map(&:with_indifferent_access)
          end

          connection.execute('CLOSE power_bi_rows')
        end
      end

      def build_sql_query
        if @include_online_applications
          build_union_sql_query
        else
          build_applications_sql_query
        end
      end

      def build_applications_sql_query
        <<~SQL.squish
          #{applications_select_sql}
          #{applications_from_sql}
          #{applications_where_sql}
          ORDER BY #{@date_field}, applications.id
        SQL
      end

      def build_union_sql_query
        <<~SQL.squish
          SELECT * FROM (
            #{applications_select_sql}
            #{applications_from_sql}
            #{applications_where_sql}
            UNION ALL
            #{online_applications_select_sql}
            #{online_applications_from_sql}
            #{online_applications_where_sql}
          ) combined
          ORDER BY combined.date_received, combined.id
        SQL
      end

      # rubocop:disable Metrics/MethodLength
      def applications_select_sql
        <<~SQL.squish
          SELECT
            applications.id,
            applications.reference,
            #{status_case_sql},
            offices.name AS office,
            jurisdictions.name AS jurisdiction,
            details.fee,
            COALESCE(applications.amount_to_pay, 0) AS amount_to_pay,
            applications.application_type,
            details.form_name AS form,
            details.refund,
            applications.income AS pre_evidence_income,
            ec.income AS post_evidence_income,
            applications.income_period,
            applicants.married,
            savings.over_66,
            applications.decision,
            CASE WHEN savings.passed = FALSE THEN 'Yes'
                 WHEN savings.passed = TRUE THEN 'No'
                 ELSE 'N/A' END AS saving_failed,
            ec.amount_to_pay AS ec_amount_to_pay,
            part_payments.outcome AS pp_outcome,
            applications.decision_cost,
            CASE WHEN applications.reference LIKE 'HWF%' THEN 'digital' ELSE 'paper' END AS source,
            CASE WHEN beo.id IS NULL THEN 'N/A'
                 WHEN beo.correct = TRUE THEN 'Yes'
                 WHEN beo.correct = FALSE THEN 'No'
            END AS benefits_granted,
            CASE WHEN appeals.id IS NULL THEN 'N/A'
                 WHEN appeals.correct = TRUE THEN 'true'
                 ELSE 'false'
            END AS passed_on_reopening_benefits,
            CASE WHEN ec.id IS NULL THEN 'no' ELSE 'yes' END AS evidence_checked,
            CASE WHEN savings.amount >= 16000 THEN NULL
                 ELSE savings.amount
            END AS savings_amount,
            CASE WHEN applications.income <= 101 THEN 'true'
                 WHEN applications.income > 101 THEN 'false'
                 ELSE 'N/A' END AS low_income_declared,
            details.date_received,
            applications.decision_date,
            details.date_fee_paid,
            applications.completed_at AS application_processed_date,
            CASE WHEN ec.income_check_type = 'paper' THEN ec.completed_at ELSE NULL END AS manual_process_date,
            oa.created_at AS date_submitted_online,
            details.statement_signed_by,
            ec.check_type AS db_evidence_check_type,
            CASE WHEN ec.id IS NOT NULL AND ec.income_check_type IS NULL
                      AND (details.calculation_scheme IS NULL OR details.calculation_scheme = 'prior_q4_23')
                 THEN 'paper'
                 ELSE ec.income_check_type END AS db_income_check_type,
            ec.hmrc_income_used AS hmrc_total_income,
            ec.outcome AS ev_check_outcome,
            #{evidence_check_type_case_sql},
            #{hmrc_response_case_sql},
            hc.error_response AS hmrc_errors,
            #{complete_processing_case_sql},
            #{additional_income_case_sql},
            CASE WHEN ec.income IS NULL THEN applications.income
                 WHEN ec.completed_at IS NOT NULL THEN ec.income
                 ELSE NULL
            END AS income_processed,
            hc.request_params AS hmrc_request_date_range
            #{benefit_check_columns("applications.application_type <> 'benefit' OR applications.benefits = FALSE OR bc.id IS NULL")}
        SQL
      end
      # rubocop:enable Metrics/MethodLength

      # rubocop:disable Metrics/MethodLength
      def applications_from_sql
        <<~SQL.squish
          FROM applications
          LEFT JOIN applicants ON applicants.application_id = applications.id
          INNER JOIN details ON details.application_id = applications.id
          INNER JOIN offices ON offices.id = applications.office_id
          LEFT JOIN jurisdictions ON jurisdictions.id = details.jurisdiction_id
          LEFT JOIN benefit_overrides beo ON beo.application_id = applications.id
          LEFT JOIN appeals ON appeals.application_id = applications.id
          LEFT JOIN evidence_checks ec ON ec.application_id = applications.id
          LEFT JOIN online_applications oa ON oa.id = applications.online_application_id
          LEFT JOIN savings ON savings.application_id = applications.id
          LEFT JOIN part_payments ON part_payments.application_id = applications.id
          LEFT JOIN (
            SELECT id AS hc_id, request_params, additional_income, error_response, evidence_check_id,
                   ROW_NUMBER() OVER (PARTITION BY evidence_check_id ORDER BY created_at DESC) AS row_number
            FROM hmrc_checks
          ) hc ON ec.id = hc.evidence_check_id AND (hc.row_number = 1 OR hc.row_number IS NULL)
          LEFT JOIN (#{latest_benefit_check_per_application_sql}) bc ON bc.app_id = applications.id AND bc.row_number = 1
        SQL
      end

      # rubocop:enable Metrics/MethodLength

      def applications_where_sql
        <<~SQL.squish
          WHERE offices.name NOT IN #{EXCLUDED_OFFICES}
            AND #{@date_field} >= '#{@date_from.strftime('%Y-%m-%d %H:%M:%S')}'
            AND #{@date_field} <= '#{@date_to.strftime('%Y-%m-%d %H:%M:%S')}'
            #{"AND applications.state #{@state_filter}" if @state_filter}
            #{'AND details.date_received IS NOT NULL' if @require_date_received}
        SQL
      end

      # rubocop:disable Metrics/MethodLength
      def online_applications_select_sql
        <<~SQL.squish
          SELECT
            oa2.id,
            oa2.reference,
            CASE WHEN oa2.date_received IS NOT NULL AND oa2.refund IS NOT NULL THEN 'Unprocessed'
                 ELSE NULL
            END AS status,
            NULL AS office,
            jurisdictions2.name AS jurisdiction,
            oa2.fee,
            COALESCE(oa2.amount, 0) AS amount_to_pay,
            NULL AS application_type,
            oa2.form_name AS form,
            oa2.refund,
            oa2.income AS pre_evidence_income,
            NULL AS post_evidence_income,
            oa2.income_period,
            oa2.married,
            oa2.over_66,
            NULL AS decision,
            'N/A' AS saving_failed,
            NULL AS ec_amount_to_pay,
            NULL AS pp_outcome,
            NULL AS decision_cost,
            CASE WHEN oa2.reference LIKE 'HWF%' THEN 'digital' ELSE 'paper' END AS source,
            'N/A' AS benefits_granted,
            'N/A' AS passed_on_reopening_benefits,
            'no' AS evidence_checked,
            NULL AS savings_amount,
            CASE WHEN oa2.income <= 101 THEN 'true'
                 WHEN oa2.income > 101 THEN 'false'
                 ELSE 'N/A' END AS low_income_declared,
            oa2.date_received,
            NULL AS decision_date,
            oa2.date_fee_paid,
            NULL AS application_processed_date,
            NULL AS manual_process_date,
            oa2.created_at AS date_submitted_online,
            oa2.statement_signed_by,
            NULL AS db_evidence_check_type,
            NULL AS db_income_check_type,
            NULL AS hmrc_total_income,
            NULL AS ev_check_outcome,
            NULL AS evidence_check_type,
            NULL AS hmrc_response,
            NULL AS hmrc_errors,
            NULL AS complete_processing,
            NULL AS additional_income,
            oa2.income AS income_processed,
            NULL AS hmrc_request_date_range
            #{benefit_check_columns('oa2.benefits = FALSE OR bc.id IS NULL')}
        SQL
      end
      # rubocop:enable Metrics/MethodLength

      def online_applications_from_sql
        <<~SQL.squish
          FROM online_applications oa2
          LEFT JOIN applications app2 ON app2.online_application_id = oa2.id
          LEFT JOIN jurisdictions jurisdictions2 ON jurisdictions2.id = oa2.jurisdiction_id
          LEFT JOIN (#{latest_benefit_check_per_record_sql}) bc ON bc.applicationable_type = 'OnlineApplication'
            AND bc.applicationable_id = oa2.id AND bc.row_number = 1
        SQL
      end

      def online_applications_where_sql
        <<~SQL.squish
          WHERE app2.id IS NULL
            AND #{@online_date_field} IS NOT NULL
            AND #{@online_date_field} >= '#{@date_from.strftime('%Y-%m-%d %H:%M:%S')}'
            AND #{@online_date_field} <= '#{@date_to.strftime('%Y-%m-%d %H:%M:%S')}'
        SQL
      end

      # rubocop:disable Metrics/MethodLength
      def evidence_check_type_case_sql
        <<~SQL.squish
          CASE WHEN ec.check_type = 'random' AND ec.income_check_type = 'paper' AND hc.hc_id IS NULL THEN 'Manual NumberRule'
               WHEN ec.check_type = 'flag' AND ec.income_check_type = 'paper' AND hc.hc_id IS NULL THEN 'Manual NIFlag'
               WHEN ec.check_type = 'ni_exist' AND ec.income_check_type = 'paper' AND hc.hc_id IS NULL THEN 'Manual NIDuplicate'
               WHEN ec.check_type = 'low_income' AND ec.income_check_type = 'paper' AND hc.hc_id IS NULL THEN 'Manual LowIncome'
               WHEN ec.check_type = 'flagExtended' AND ec.income_check_type = 'paper' AND hc.hc_id IS NULL THEN 'Manual FlagExtended'
               WHEN ec.check_type = 'random' AND ec.income_check_type = 'hmrc' THEN 'HMRC NumberRule'
               WHEN ec.check_type = 'flag' AND ec.income_check_type = 'hmrc' THEN 'HMRC NIFlag'
               WHEN ec.check_type = 'ni_exist' AND ec.income_check_type = 'hmrc' THEN 'HMRC NIDuplicate'
               WHEN ec.check_type = 'low_income' AND ec.income_check_type = 'hmrc' THEN 'HMRC LowIncome'
               WHEN ec.check_type = 'flagExtended' AND ec.income_check_type = 'hmrc' THEN 'HMRC FlagExtended'
               WHEN ec.check_type = 'ni_exist' AND ec.income_check_type = 'paper' AND hc.hc_id IS NOT NULL THEN 'ManualAfterHMRC'
               WHEN ec.check_type = 'flag' AND ec.income_check_type = 'paper' AND hc.hc_id IS NOT NULL THEN 'ManualAfterHMRC'
               WHEN ec.check_type = 'random' AND ec.income_check_type = 'paper' AND hc.hc_id IS NOT NULL THEN 'ManualAfterHMRC'
               WHEN ec.check_type = 'low_income' AND ec.income_check_type = 'paper' AND hc.hc_id IS NOT NULL THEN 'ManualAfterHMRC'
               WHEN ec.check_type = 'flagExtended' AND ec.income_check_type = 'paper' AND hc.hc_id IS NOT NULL THEN 'ManualAfterHMRC'
               ELSE NULL
          END AS evidence_check_type
        SQL
      end

      # rubocop:enable Metrics/MethodLength

      def hmrc_response_case_sql
        <<~SQL.squish
          CASE WHEN hc.hc_id IS NULL THEN NULL
               WHEN hc.hc_id IS NOT NULL AND hc.error_response IS NULL THEN 'Yes'
               WHEN hc.hc_id IS NOT NULL AND hc.error_response IS NOT NULL THEN 'No'
               ELSE NULL
          END AS hmrc_response
        SQL
      end

      def complete_processing_case_sql
        <<~SQL.squish
          CASE WHEN hc.hc_id IS NULL THEN NULL
               WHEN hc.hc_id IS NOT NULL AND ec.completed_at IS NOT NULL THEN 'Yes'
               WHEN hc.hc_id IS NOT NULL AND ec.completed_at IS NULL THEN 'No'
               ELSE NULL
          END AS complete_processing
        SQL
      end

      def status_case_sql
        <<~SQL.squish
          CASE WHEN applications.state = #{Application.states[:waiting_for_evidence]} THEN 'Waiting for evidence'
               WHEN applications.state = #{Application.states[:waiting_for_part_payment]} THEN 'Waiting for part-payment'
               WHEN applications.state = #{Application.states[:deleted]} THEN 'Deleted'
               WHEN applications.state = #{Application.states[:processed]} THEN 'Completed'
               WHEN details.date_received IS NOT NULL AND COALESCE(details.refund, oa.refund) IS NOT NULL AND applications.completed_at IS NULL THEN 'Unprocessed'
               ELSE NULL
          END AS status
        SQL
      end

      def additional_income_case_sql
        <<~SQL.squish
          CASE WHEN hc.additional_income IS NULL THEN NULL
               WHEN hc.additional_income IS NOT NULL AND ec.income_check_type = 'paper' THEN NULL
               WHEN hc.additional_income IS NOT NULL AND ec.income_check_type = 'hmrc'
                 AND hc.additional_income > 0 THEN hc.additional_income
               ELSE NULL
          END AS additional_income
        SQL
      end

      # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
      def build_csv_row(row)
        columns = [
          row['id'],
          row['reference'] || 'N/A',
          row['status'],
          row['office'],
          row['jurisdiction'],
          row['fee'],
          estimated_applicant_pay(row),
          estimated_cost(row),
          row['application_type'],
          row['form'] || 'N/A',
          row['refund'],
          row['pre_evidence_income'],
          row['post_evidence_income'],
          row['income_period'],
          row['married'],
          pension_age(row),
          row['decision'],
          row['saving_failed'],
          final_applicant_pays(row),
          row['decision_cost'],
          row['source'],
          row['benefits_granted'],
          row['passed_on_reopening_benefits'],
          row['evidence_checked'],
          row['savings_amount'],
          row['pp_outcome'],
          row['low_income_declared'],
          format_date(row['date_received']),
          format_date(row['decision_date']),
          format_date(row['date_fee_paid']),
          format_date(row['application_processed_date']),
          format_date(row['manual_process_date']),
          format_date(row['date_submitted_online']),
          row['statement_signed_by'],
          row['db_evidence_check_type'].presence || 'N/A',
          row['db_income_check_type'],
          row['hmrc_total_income'],
          row['ev_check_outcome'],
          row['evidence_check_type'],
          row['hmrc_response'],
          row['hmrc_errors'],
          row['complete_processing'],
          row['additional_income'],
          row['income_processed'],
          format_hmrc_date_range(row['hmrc_request_date_range'])
        ]
        columns += row.values_at(*BENEFIT_CHECK_KEYS) if benefit_check_columns?
        columns
      end
      # rubocop:enable Metrics/AbcSize, Metrics/MethodLength

      def estimated_applicant_pay(row)
        row['amount_to_pay'] || 0
      end

      def estimated_cost(row)
        fee = row['fee'].to_f
        amount_to_pay = row['amount_to_pay'].to_f
        fee - amount_to_pay
      end

      def final_applicant_pays(row)
        pp_outcome = row['pp_outcome']
        return row['fee'] if pp_outcome.present? && pp_outcome != 'part'
        # The final decision wins over amount_to_pay: full pays nothing, none pays the fee - see CHANGELOG.md
        return 0.0 if row['decision'] == 'full'
        return row['fee'] if row['decision'] == 'none'

        row['ec_amount_to_pay'] || row['amount_to_pay'] || 0
      end

      def pension_age(row)
        row['over_66'] == true ? 'Yes' : 'No'
      end

      def format_date(value)
        return 'N/A' if value.blank?

        value.respond_to?(:strftime) ? value.strftime('%d/%m/%Y') : value.to_s
      end

      def format_hmrc_date_range(value)
        return 'N/A' if value.blank?

        params = YAML.safe_load(value, permitted_classes: [Symbol, Date])
        date_range = params[:date_range] || params['date_range']
        return 'N/A' unless date_range

        "#{date_range[:from] || date_range['from']} - #{date_range[:to] || date_range['to']}"
      rescue StandardError
        'N/A'
      end

      def zip_file
        log "Compressing to zip..."
        FileUtils.rm_f(@zipfile_path)

        Zip::File.open(@zipfile_path, create: true) do |zipfile|
          zipfile.add(@csv_file_name, @csv_file_path)
        end

        FileUtils.rm_f(@csv_file_path)
        log "  Compressed: #{File.size(@zipfile_path)} bytes"
      end

      def log(message)
        puts message if @verbose # rubocop:disable Rails/Output
      end
    end
  end
end
# rubocop:enable Metrics/ClassLength
