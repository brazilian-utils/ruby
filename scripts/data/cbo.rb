# frozen_string_literal: true

require 'digest'
require_relative '../datasets'

module Datasets
  # Occupations of the CBO 2002, from the "Estrutura CBO (CSV)" of the Ministério
  # do Trabalho. The site only serves it after a reCAPTCHA, so the file is kept
  # here: download a new release by hand, review it, replace the file and update
  # SHA256.
  # @see https://cbo.mte.gov.br/cbosite/pages/downloads.jsf
  module CBO
    FILE = File.join(__dir__, 'cbo2002-ocupacao.csv')
    SHA256 = 'ad775f2f0b662cf1b702a9c610ed168a8dbf3a407fc67c81cc3b012e447f9893'
    HEADER = %w[CODIGO TITULO].freeze
    MINIMUM = 2500

    module_function

    # @return [Hash] code => title
    def parse(csv)
      header, *rows = csv.split(/\r?\n/).map { |line| line.split(';', 2).map(&:strip) }
      raise "The header of the CBO is not #{HEADER.join(';')}" unless header == HEADER

      rows.select { |code, title| code.to_s.match?(/\A\d{6}\z/) && !title.to_s.empty? }.to_h
    end

    # The table is the file: an occupation the ministry withdrew leaves it.
    def render(titles)
      Datasets.single_line(titles.sort.to_h)
    end
  end

  run(__FILE__) do
    bytes = File.binread(CBO::FILE)
    digest = Digest::SHA256.hexdigest(bytes)
    raise "#{CBO::FILE} has the SHA-256 #{digest}, not the reviewed one" unless digest == CBO::SHA256

    titles = CBO.parse(bytes.force_encoding('ISO-8859-1').encode('UTF-8'))
    write('cbo.json', CBO.render(ensure_complete('CBO', titles, CBO::MINIMUM)))
  end
end
