# frozen_string_literal: true

require_relative '../datasets'

module Datasets
  # Service list of the Lei Complementar 116/2003, from the "Anexo B" of the
  # NFS-e. SOURCE takes the workbook.
  # @see https://www.gov.br/nfse/pt-br/biblioteca/documentacao-tecnica/documentacao-atual
  module ServiceItems
    PAGE = 'https://www.gov.br/nfse/pt-br/biblioteca/documentacao-tecnica/documentacao-atual'
    # The page has its content as JSON, with every slash written as \u002F.
    LINK = %r{https://www\.gov\.br/nfse/[^"\\\s]*/(anexo[-_]b-nbs2-lista[-_]servico[-_]nacional[^"\\\s/]*\.xlsx)}i.freeze
    # Without it the portal answers a page about the file.
    DOWNLOAD = '/@@download/file'
    SHEET = 'LISTA.SERV.NAC.'
    HEADER = ['CÓDIGO DE TRIBUTAÇÃO NACIONAL', 'ITEM', 'SUBITEM', 'DESDOBRO NACIONAL', 'DESCRIÇÃO'].freeze
    # The items after 40 are of the NFS-e, not of the law.
    LAST_ITEM = 40
    MINIMUM = 190

    module_function

    def workbook_url(html)
      links = html.gsub('\u002F', '/').to_enum(:scan, LINK).map { Regexp.last_match }
      raise 'The NFS-e documentation page has no link to the Anexo B' if links.empty?

      # The names differ only in the version and the date: the last one is the newest.
      links.max_by { |link| link[1] }[0] + DOWNLOAD
    end

    # @return [Hash] subitem ('0102') => description
    def parse(rows)
      header, *body = rows
      raise "The header of #{SHEET} is not #{HEADER.join('|')}" unless header == HEADER

      body.each_with_object({}) do |(_, item, subitem, split, description), subitems|
        next unless item.to_i.between?(1, LAST_ITEM) && subitem.to_i.positive? && split == '0'

        text = Datasets.squish(description.to_s)
        subitems[item.rjust(2, '0') + subitem.rjust(2, '0')] = text unless text.empty?
      end.sort.to_h
    end
  end

  run(__FILE__) do
    url = ENV['SOURCE'].to_s.empty? ? ServiceItems.workbook_url(fetch(ServiceItems::PAGE).force_encoding('UTF-8')) : nil
    subitems = ServiceItems.parse(read_xlsx(source(url)).fetch(ServiceItems::SHEET))
    write('service_items.json', pretty(ensure_complete('Service list', subitems, ServiceItems::MINIMUM)))
  end
end
