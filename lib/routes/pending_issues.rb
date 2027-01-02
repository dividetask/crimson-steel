# Pending Issues (docs/project/pending_issues.md): DM only, and only on a
# development checkout — on production the page does not exist.

before '/pending-issues*' do
  halt 404 unless ReleaseChannel.development?
  redirect '/character-sheets' unless dm?
end

get '/pending-issues' do
  @issues  = PendingIssues.all
  @loaded  = PendingIssues.loaded
  @earlier = PendingIssues.earlier_backups
  @notice  = session.delete(:pending_issues_notice)
  erb :pending_issues
end

post '/pending-issues/:id/load' do
  issue = PendingIssues.find(params[:id]) or halt 404
  halt 400, "#{issue.id} has no data folder" unless issue.data?
  session[:pending_issues_notice] =
    begin
      PendingIssues.load!(issue)
      "Loaded the data for #{issue.title}."
    rescue PendingIssues::EarlierBackups
      'Restore or delete the earlier backups first.'
    end
  redirect '/pending-issues', 303
end

post '/pending-issues/restore' do
  session[:pending_issues_notice] = PendingIssues.restore! ? 'The live campaign is back.' : 'No set-up is loaded.'
  redirect '/pending-issues', 303
end

post '/pending-issues/backups/:name/restore' do
  name = PendingIssues.restore_earlier!(params[:name])
  session[:pending_issues_notice] = name ? "Restored #{name}." : 'No such backup.'
  redirect '/pending-issues', 303
end

post '/pending-issues/backups/:name/delete' do
  name = PendingIssues.delete_earlier!(params[:name])
  session[:pending_issues_notice] = name ? "Deleted #{name}." : 'No such backup.'
  redirect '/pending-issues', 303
end
