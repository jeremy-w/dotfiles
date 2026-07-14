function parallel-jj-pending --description 'List all mutable, non-empty changes in JJ repos within the current directory.'
    parallel --tagstring '{= s|/\.jj$|| =}' \
        'jj --repository {//} log --no-graph -r "mutable() & ~empty()" -T "format_commit_description_summary(self) ++ \"\n\""' \
        ::: */.jj
end
