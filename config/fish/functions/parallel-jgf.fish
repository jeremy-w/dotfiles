function parallel-jgf --description 'Run jgf in all JJ repos that are direct children of the current directory.'
    parallel --color --tagstring '{= s|/\.jj$|| =}' \
        'jj git fetch --repository {//} 2>&1 | grep -Ev "^Nothing changed\.\$|Fetching from Git remotes:"' \
        ::: */.jj
end
