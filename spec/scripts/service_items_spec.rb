require 'spec_helper'
require_relative '../../scripts/data/service_items'

RSpec.describe Datasets::ServiceItems do
  it 'finds the newest workbook in the documentation page' do
    folder = 'https:\u002F\u002Fwww.gov.br\u002Fnfse\u002Fx\u002F'
    html = %w[1.01-20260122 1.02-20260301 1.00-20251210].map do |version|
      %("#{folder}anexo-b-nbs2-lista-servico-nacional-snnfse-v#{version}.xlsx")
    end.join(',')

    expect(described_class.workbook_url(html)).to eq(
      'https://www.gov.br/nfse/x/anexo-b-nbs2-lista-servico-nacional-snnfse-v1.02-20260301.xlsx/@@download/file'
    )
    expect { described_class.workbook_url('') }.to raise_error(/no link/)
  end

  it 'reads the subitems of the law' do
    rows = [
      described_class::HEADER,
      ['010000', '1', '0', '0', 'Item'], ['010200', '1', '2', '0', " Programação.\n"],
      ['010201', '1', '2', '1', 'Desdobro'], ['010100', '01', '01', '0', 'Análise.'], ['990100', '99', '1', '0', 'Fora']
    ]

    expect(described_class.parse(rows).to_a).to eq([['0101', 'Análise.'], ['0102', 'Programação.']])
  end

  it 'rejects another header' do
    expect { described_class.parse([%w[A B]]) }.to raise_error(/header/)
  end
end
