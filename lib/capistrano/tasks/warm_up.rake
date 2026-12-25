# Opens the main pages once after a deploy. The first request starts the new version (a few seconds),
# and the first view of each grid builds its rows (see GridCache); this way no visitor waits for that.
namespace :deploy do
  task :warm_up do
    on roles(:web) do
      %w[about sections manuscripts booklist_sections booklists titles apocrypha people contents texts booklets].each do |page|
        url = "https://apocrypharius.com/#{page}"
        status = capture(:curl, "-s -o /dev/null -m 60 --resolve apocrypharius.com:443:127.0.0.1 -w '%{http_code}' #{url}", raise_on_non_zero_exit: false)
        status.strip == "200" ? info("#{page}: OK") : warn("#{page} answered #{status.strip.inspect}, not 200. Please check #{url}")
      end
    end
  end
  after "passenger:restart", "deploy:warm_up"
end
