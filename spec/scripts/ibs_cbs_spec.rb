require 'spec_helper'
require_relative '../../scripts/data/ibs_cbs'

RSpec.describe Datasets::IBSCBS do
  let(:cst) { [['CST-IBS/CBS', 'Descrição CST-IBS/CBS'], ['200', 'Alíquota reduzida'], ['000', 'Tributação  integral']] }
  let(:header) { ['CST-IBS/CBS', 'Descrição CST-IBS/CBS', 'cClassTrib', 'Nome cClassTrib', 'Descrição cClassTrib', 'dIniVig', 'dFimVig'] }
  # 46023 is 2026-01-01.
  let(:today) { Date.new(2026, 1, 1) }

  it 'finds the table published last' do
    link = ->(id, title) { %(<a href="exibirArquivo.aspx?conteudo=#{id}"><span>#{title}</span></a>) }
    html = link.call('a b=', 'Tabela de Código de Classificação Tributária do IBS e da CBS - Publicada em 02/01/2026') +
           link.call('c', 'Tabela de Classificação Tributária do IBS e da CBS - Publicada em 30/12/2025') + link.call('d', 'Outra')

    expect(described_class.workbook_url(html)).to eq("#{described_class::PORTAL}exibirArquivo.aspx?conteudo=a+b=")
    expect { described_class.workbook_url('') }.to raise_error(/no cClassTrib table/)
  end

  it 'reads the CST and the cClassTrib in force' do
    codes = [
      header, ['200', 'x', '200001', 'Nome', 'Texto', '46023', ''], ['000', 'x', '000001', 'N', 'D', '', '46023'],
      ['000', 'x', '000002', 'N', 'D', '46024', ''], ['000', 'x', '000003', 'N', 'D', '', '46022']
    ]

    expect(described_class.parse([cst, codes], today).map(&:to_a)).to eq([
      [['000', 'Tributação integral'], ['200', 'Alíquota reduzida']],
      [['000001', { 'name' => 'N', 'description' => 'D' }], ['200001', { 'name' => 'Nome', 'description' => 'Texto' }]]
    ])
  end

  it 'rejects a cClassTrib that does not match its CST' do
    codes = [header, ['200', 'x', '000001', 'N', 'D', '', '']]

    expect { described_class.parse([cst, codes], today) }.to raise_error(/000001/)
  end
end
