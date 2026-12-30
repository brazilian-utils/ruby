# frozen_string_literal: true

require 'date'
require_relative '../datasets'

module Datasets
  # CST-IBS/CBS and cClassTrib, from the last "Tabela de Classificação
  # Tributária do IBS e da CBS" of the Portal da NF-e. SOURCE takes the workbook.
  # @see https://www.nfe.fazenda.gov.br/portal/listaConteudo.aspx?tipoConteudo=/NJarYc9nus=
  module IBSCBS
    PORTAL = 'https://www.nfe.fazenda.gov.br/portal/'
    LISTING = "#{PORTAL}listaConteudo.aspx?tipoConteudo=/NJarYc9nus=".freeze
    # Without it the portal redirects forever.
    HEADERS = { 'Cookie' => 'AspxAutoDetectCookieSupport=1' }.freeze
    # The chain of the portal ends at the "ISRG Root YR" of Let's Encrypt, which
    # many systems do not ship yet. This is its copy signed by the ISRG Root X1.
    # @see https://letsencrypt.org/certificates/
    ROOT = File.join(__dir__, 'isrg-root-yr-by-x1.pem')
    LINK = %r{<a[^>]*href="(exibirArquivo\.aspx\?conteudo=[^"]*)"[^>]*>(.*?)</a>}m.freeze
    TITLE = %r{Tabela de (?:Código de )?Classificação Tributária do IBS.*Publicada em (\d{2})/(\d{2})/(\d{4})}.freeze
    MINIMUM_CST = 15
    MINIMUM_CLASS_TRIB = 150

    module_function

    # URL of the table published last.
    def workbook_url(html)
      tables = html.scan(LINK).filter_map do |href, body|
        title = Datasets.squish(Datasets.decode_entities(body.gsub(/<[^>]+>/, ' ')))
        match = TITLE.match(title) or next
        [match.captures.reverse, URI.join(PORTAL, Datasets.decode_entities(href).tr(' ', '+')).to_s]
      end
      raise 'The Portal da NF-e lists no cClassTrib table' if tables.empty?

      tables.max_by(&:first).last
    end

    # @return [Array<Hash>] CST => description, and code => { 'name', 'description' }
    #   of the codes in force
    def parse(sheets, today = Date.today)
      rows = sheets.flat_map { |sheet| to_records(sheet) }
      cst = parse_cst(rows)
      codes = rows.select { |row| row.key?('cClassTrib') && in_force?(row, today) }
      [cst.sort.to_h, codes.to_h { |row| class_trib(row, cst) }.sort.to_h]
    end

    def to_records(sheet)
      header, *body = sheet.map { |row| row.map { |cell| Datasets.squish(cell) } }
      body.map { |row| header.zip(row).reject { |name, value| name.empty? || value.to_s.empty? }.to_h }
    end

    def parse_cst(rows)
      rows = rows.reject { |row| row.key?('cClassTrib') || !row.key?('CST-IBS/CBS') || !row.key?('Descrição CST-IBS/CBS') }
      rows.to_h do |row|
        code = row['CST-IBS/CBS']
        raise "#{code} is not a CST of 3 digits" unless code.match?(/\A\d{3}\z/)

        [code, row['Descrição CST-IBS/CBS']]
      end
    end

    def class_trib(row, cst)
      code = row['cClassTrib']
      unless code.match?(/\A\d{6}\z/) && code.start_with?(row['CST-IBS/CBS'].to_s) && cst.key?(code[0, 3])
        raise "The cClassTrib #{code} does not start with a known CST"
      end

      [code, { 'name' => row.fetch('Nome cClassTrib'), 'description' => row.fetch('Descrição cClassTrib') }]
    end

    def in_force?(row, today)
      start, finish = row.values_at('dIniVig', 'dFimVig').map { |serial| serial && (Date.new(1899, 12, 30) + Float(serial).floor) }
      (start.nil? || start <= today) && (finish.nil? || today <= finish)
    end
  end

  run(__FILE__) do
    url = IBSCBS.workbook_url(fetch(IBSCBS::LISTING, IBSCBS::HEADERS, ca_file: IBSCBS::ROOT).force_encoding('UTF-8')) if ENV['SOURCE'].to_s.empty?
    cst, class_trib = IBSCBS.parse(read_xlsx(source(url, IBSCBS::HEADERS, ca_file: IBSCBS::ROOT)).values)
    ensure_complete('CST-IBS/CBS', cst, IBSCBS::MINIMUM_CST)
    ensure_complete('cClassTrib', class_trib, IBSCBS::MINIMUM_CLASS_TRIB)
    write('cst_ibs_cbs.json', pretty(cst))
    write('class_trib.json', pretty(class_trib))
  end
end
