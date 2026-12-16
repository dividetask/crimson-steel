# Pending Issues (docs/project/pending_issues.md): DM only, and only on a
# development checkout — on production the page does not exist.

before '/pending-issues*' do
  halt 404 unless ReleaseChannel.development?
  redirect '/character-sheets' unless dm_view?
end

get '/pending-issues' do
  @issues  = PendingIssues.all
  @backups = PendingIssues.backups.map { |d| File.basename(d) }
  @notice  = session.delete(:pending_issues_notice)
  erb :pending_issues
end

post '/pending-issues/:id/load' do
  issue = PendingIssues.find(params[:id]) or halt 404
  halt 400, "#{issue.id} has no data folder" unless issue.data?
  PendingIssues.load!(issue)
  session[:pending_issues_notice] = "Loaded the data for #{issue.title}."
  redirect '/pending-issues', 303
end

post '/pending-issues/restore' do
  restored = PendingIssues.restore!
  session[:pending_issues_notice] = restored ? "Restored #{restored}." : 'No backup to restore.'
  redirect '/pending-issues', 303
end
