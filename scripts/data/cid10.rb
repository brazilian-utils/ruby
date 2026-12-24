# frozen_string_literal: true

require 'digest'
require_relative '../datasets'

module Datasets
  # CID-10 (V2008), from the CSV files of the DATASUS.
  # @see http://www2.datasus.gov.br/cid10/V2008/descrcsv.htm
  module CID10
    URL = 'http://www2.datasus.gov.br/cid10/V2008/downloads/CID10CSV.zip'
    # The site has no HTTPS: the digest is what tells that the file is the reviewed one.
    SHA256 = '84f23809275575f751255048064bbb244b0de33fd5987ab98df0f98e5f5d2c95'
    TABLES = { 'CID-10-CATEGORIAS.CSV' => 'CAT', 'CID-10-SUBCATEGORIAS.CSV' => 'SUBCAT' }.freeze
    # Codes created after V2008, as in the CID10.DBF of the SIM.
    # @see ftp://ftp.datasus.gov.br/dissemin/publicos/SIM/CID10/TABELAS/CID10.DBF
    ADDITIONS = {
      'U07' => 'Uso emergencial do U07',
      'U070' => 'Doença por cigarro eletrônico',
      'U071' => 'Infecção pelo novo Coronavírus (COVID-19)',
      'U072' => 'COVID-19, vírus não identificado'
    }.freeze
    MINIMUM = 14_000

    module_function

    # @param files [Hash] file name => content in ISO-8859-1
    # @return [Hash] code => description
    def parse(files)
      codes = TABLES.reduce({}) do |all, (file, column)|
        csv = files.fetch(file).dup.force_encoding('ISO-8859-1').encode('UTF-8')
        all.merge(parse_table(file, column, csv))
      end
      repeated = codes.keys & ADDITIONS.keys
      raise "The tables already have #{repeated.join(', ')}" if repeated.any?

      codes.merge(ADDITIONS).sort.to_h
    end

    def parse_table(file, column, csv)
      header, *rows = csv.split(/\r?\n/).map { |line| line.split(';').map(&:strip) }
      code_index = header.to_a.index(column)
      description_index = header.to_a.index('DESCRICAO')
      raise "#{file} has no #{column} or DESCRICAO column" unless code_index && description_index

      rows.map { |row| row.values_at(code_index, description_index).map(&:to_s) }
          .select { |code, description| code.match?(/\A[A-Z]\d{2}\d?\z/) && !description.empty? }.to_h
    end
  end

  run(__FILE__) do
    zip = source(CID10::URL)
    digest = Digest::SHA256.hexdigest(zip)
    raise "The CID-10 zip has the SHA-256 #{digest}, not the reviewed one" unless digest == CID10::SHA256

    write('cid10.json', pretty(ensure_complete('CID-10', CID10.parse(unzip(zip)), CID10::MINIMUM)))
  end
end
