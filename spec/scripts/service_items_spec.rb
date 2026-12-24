require 'spec_helper'
require_relative '../../scripts/data/service_items'

RSpec.describe Datasets::ServiceItems do
  it 'finds the workbook in the documentation page' do
    html = '<a href="/nfse/x/anexo_b-nbs2-lista_servico_nacional-snnfse-v1.xlsx">Anexo B</a>'

    expect(described_class.workbook_url(html)).to eq('https://www.gov.br/nfse/x/anexo_b-nbs2-lista_servico_nacional-snnfse-v1.xlsx')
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
