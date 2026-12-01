module GuideHelper

  def knowledge_central_url
    'https://justiceuk.sharepoint.com/sites/knowledgecentral/SitePages/Help-With-Fees.aspx'
  end

  def how_to_url
    'https://justiceuk.sharepoint.com/:w:/r/sites/knowledgecentral/_layouts/15/Doc.aspx?sourcedoc=%7B5D999F01-6E39-4EB6-8703-E3E4A0262580%7D&file=how-to-guide_wordversion.docx&action=default&mobileredirect=true'
  end

  def old_process_application_url
    'https://intranet.justice.gov.uk/documents/2021/11/processing-a-help-with-fees-application.docx'
  end

  def new_process_application_url
    if Settings.dwp_api_enabled == true
      'https://justiceuk.sharepoint.com/:w:/r/sites/knowledgecentral/Shared%20Documents/Cross-Jurisdiction/Help%20with%20Fees/Job%20Cards/Processing%20a%20paper%20Help%20with%20Fees%20application.docx?d=w16e76ffee0614a44b9e095196dd137c3&csf=1&web=1&e=sgEdnc&isSPOFile=1'
    else
      'https://justiceuk.sharepoint.com/:w:/r/sites/knowledgecentral/_layouts/15/Doc.aspx?sourcedoc=%7BB62AF5DB-DF50-4415-A261-A4598E61B298%7D&file=Process%20a%20paper%20HWF%20application%20-%20Jobcard_word%20version.docx&action=default&mobileredirect=true'
    end
  end

  def old_evidence_checks_url
    'https://intranet.justice.gov.uk/documents/2020/12/help-with-fees-processing-evidence-job-card.pdf'
  end

  def new_evidence_checks_url
    if Settings.dwp_api_enabled == true
      'https://justiceuk.sharepoint.com/:w:/r/sites/knowledgecentral/Shared%20Documents/Cross-Jurisdiction/Help%20with%20Fees/Job%20Cards/Processing%20manual%20evidence%20for%20a%20Help%20with%20Fees%20Application.docx?d=wb9f4849824cd4e73b4185a24d1dca202&csf=1&web=1&e=lExQ4P&isSPOFile=1'
    else
      'https://justiceuk.sharepoint.com/:w:/r/sites/knowledgecentral/_layouts/15/Doc.aspx?sourcedoc=%7B40446293-A8A9-4003-B09E-F228F727A441%7D&file=Processing%20HWF%20evidence-%20Jobcard_word%20version.docx&action=default&mobileredirect=true'
    end
  end

  def part_payment_url
    if Settings.dwp_api_enabled == true
      'https://justiceuk.sharepoint.com/:w:/r/sites/knowledgecentral/Shared%20Documents/Cross-Jurisdiction/Help%20with%20Fees/Job%20Cards/Processing%20a%20Help%20with%20Fees%20part%20payment.docx?d=w030275ccc48141329be20a8e9f0fe129&csf=1&web=1&e=96XSo9&isSPOFile=1'
    else
      'https://justiceuk.sharepoint.com/:w:/r/sites/knowledgecentral/_layouts/15/Doc.aspx?sourcedoc=%7BA5D5C042-C211-45A6-B1C5-22275AC6E0C5%7D&file=Processing%20a%20part-payment%20-%20Jobcard_word%20version.docx&action=default&mobileredirect=true'
    end
  end

  def processing_paper_applications_job_card_url
    'https://justiceuk.sharepoint.com/:w:/r/sites/knowledgecentral/_layouts/15/Doc.aspx?sourcedoc=%7BB62AF5DB-DF50-4415-A261-A4598E61B298%7D&file=Process%20a%20paper%20HWF%20application%20-%20Jobcard_word%20version.docx&action=default&mobileredirect=true'
  end
end
