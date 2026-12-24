require "bundler/gem_tasks"
require "rspec/core/rake_task"

RSpec::Core::RakeTask.new(:spec)

task :default => :spec

generators = Dir[File.expand_path("scripts/data/*.rb", __dir__)].sort

namespace :data do
  generators.each do |script|
    name = File.basename(script, ".rb")
    desc "Generate the #{name} data from its official source"
    task(name) { ruby script }
  end
end

desc "Generate every data file that has a script, from the official sources"
task :data => generators.map { |script| "data:#{File.basename(script, '.rb')}" }
