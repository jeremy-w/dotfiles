function parallel-jj-pending --description 'List all mutable, non-empty changes in JJ repos within the current directory.'
    parallel --color --tag 'jj --repository {//} log -r "mutable() & ~empty()"' -T builtin_log_oneline ::: */.jj
end
