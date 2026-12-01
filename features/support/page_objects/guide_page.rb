class GuidePage < BasePage
  set_url '/guide'

  section :content, '#content' do
    element :guide_header, 'h1', text: 'We have guidance'
    element :guide_body, 'p', text: 'We have guidance on how to process an application, deal with evidence checks, part-payments, appeals and fraud.'
    element :knowledge_central_text, 'p', text: 'All our Help with Fees guidance and support documents are hosted on Knowledge Central'
    element :knowledge_central_link, 'a', text: 'Knowledge Central'
    elements :guide_tiles, '.guide-cols'
  end
end
