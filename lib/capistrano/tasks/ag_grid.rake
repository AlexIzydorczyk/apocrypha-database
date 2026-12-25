# AG Grid Enterprise is commercial software, so it isn't kept in this public repository. A deploy puts
# it in vendor/javascript before the assets are compiled. It is downloaded once per version, and checked.
# To change the version, change it here (with its checksum) and in app/helpers/application_helper.rb.
namespace :deploy do
  task :ag_grid do
    version = "29.3.5"
    sha384 = "dad14803dae1e12fedfa46f8c1a4ecb6d1863682aa21f3b627492e3c18663994480d338eea01d301436d403a908aff7a"
    on roles(:web) do
      kept = "#{shared_path}/libraries/ag-grid-enterprise-#{version}.min.js"
      unless test("[ -f #{kept} ]")
        execute :mkdir, "-p", "#{shared_path}/libraries"
        execute :curl, "-fsS --retry 5 -o #{kept}.new https://cdn.jsdelivr.net/npm/ag-grid-enterprise@#{version}/dist/ag-grid-enterprise.min.js"
        execute "echo '#{sha384}  #{kept}.new' | sha384sum --check --quiet"
        execute :mv, "#{kept}.new", kept
      end
      execute :cp, kept, "#{release_path}/vendor/javascript/ag-grid-enterprise.min.js"
    end
  end
  before "deploy:assets:precompile", "deploy:ag_grid"
end
