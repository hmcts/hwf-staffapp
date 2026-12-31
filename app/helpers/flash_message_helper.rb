module FlashMessageHelper
  def format_managers_contacts(managers)
    if managers.empty?
      'a manager'
    else
      links = managers.map { |m| link_to(m.name, mailto_address([m])) }
      to_sentence(links, two_words_connector: ' or ', last_word_connector: ' or ')
    end
  end

  def format_managers_combined_contacts(managers, start_sentence = false)
    if managers.empty?
      start_sentence ? 'A manager' : 'a manager'
    else
      link_text = start_sentence ? 'Managers' : 'managers'
      link_to(link_text, mailto_address(managers))
    end
  end

  # Error and flash messages can contain a link, all other HTML is removed
  def message_with_links(message)
    sanitize(message, tags: ['a'], attributes: ['href'])
  end

  def devise_reset_token_error?
    resource && resource.errors.messages.key?(:reset_password_token)
  end

  private

  def mailto_address(managers)
    emails = managers.map { |m| ERB::Util.url_encode(m.email).gsub('%40', '@') }
    "mailto:#{emails.join(';')}"
  end
end
