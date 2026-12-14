# frozen_string_literal: true

require 'rake/testtask'

Rake::TestTask.new(:unit) { |t| t.pattern = 'unit_test.rb' }
Rake::TestTask.new(:acceptance) { |t| t.pattern = 'acceptance_test.rb' }
Rake::TestTask.new(:test) { |t| t.pattern = '*_test.rb' }

desc 'Run tests whenever Ruby files change'
task :watch do
  sh 'filewatcher', '--immediate', '*.rb', 'rake test'
end

task default: :test
