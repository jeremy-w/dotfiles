function sectigo-blocked-prs
    gh search prs --json title,url,repository,number --template '{{- range . -}}
    - {{.repository.name}} #{{.number}}: [{{.title}}]({{.url}})
{{end}}' -- is:pr state:open archived:false \
    \(author:@jeremy-w OR author:@saifina OR author:@pascalallen OR author:@kapil-chandra OR author:@clintlmartinIX\) \
    \(org:sectigo OR org:sectigo-eng\) \
    -repo:sectigo/isara-acv -repo:sectigo/isara-aces -repo:sectigo/isara-advance-app-infra -repo:sectigo/isara-advance-cd-demo -repo:sectigo/isara-advance-cd-development -repo:sectigo/isara-advance-cd-nonproduction -repo:sectigo/isara-advance-cd-production -repo:sectigo/isara-advance-planning -repo:sectigo/isara-advance -repo:sectigo/napoleon-app-infra -repo:sectigo/isara-advance-smoke-tests \
    sort:created-asc
end
