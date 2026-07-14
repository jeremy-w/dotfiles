function parallel-jj-move-to-tip
    # not actually parallel, but captures the "works on all of em" spirit
    # works only on folders within PWD.
    for k in (fd -t d -d 1)
        if test -d $k/.jj
            echo (set_color --bold blue)"updating $k"(set_color --reset)

            if test -z (jj -R $k log --no-graph -T 'commit_id' -r 'trunk():: & @')
                jj -R $k new 'trunk()'
            else
                echo "  already located atop trunk()"
            end
        end
    end
end
