function sectigo-self-blocked --description 'PRs that we need to unblock ourselves on, as Markdown'
    argparse h/help 'b/by=' -- $argv; or return 2
    if set -q _flag_help
        echo 'usage: sectigo-self-blocked [--by state|author|reviewer]'
        echo
        echo 'Open PRs by our team in the repos where our approval unblocks merge,'
        echo 'grouped by what is holding them up (default), by author, or by reviewer.'
        return 0
    end
    set -l by state
    set -q _flag_by; and set by $_flag_by
    if not contains -- $by state author reviewer
        echo "sectigo-self-blocked: --by must be state, author, or reviewer" >&2
        return 2
    end

    # "We" are the authors whose PRs we care about; reviewers must be one of us, too.
    set -l team jeremy-w saifina pascalallen kapil-chandra clintlmartinIX
    set -l repos \
        sectigo/isara-acv \
        sectigo/isara-advance-app-infra \
        sectigo/isara-advance-cd-demo \
        sectigo/isara-advance-cd-development \
        sectigo/isara-advance-cd-nonproduction \
        sectigo/isara-advance-cd-production \
        sectigo/isara-advance-planning \
        sectigo/isara-advance \
        sectigo/napoleon-app-infra \
        sectigo/isara-advance-smoke-tests

    # The advanced search type (ISSUE_ADVANCED) is what supports nested OR groups like
    # the web UI does; the default ISSUE search type returns 0 for them.
    set -l repo_terms (string replace -r '^' 'repo:' -- $repos | string join ' OR ')
    set -l author_terms (string replace -r '^' 'author:' -- $team | string join ' OR ')
    set -l search "is:pr state:open archived:false (org:sectigo OR org:sectigo-eng) ($repo_terms) ($author_terms) sort:created-asc"

    set -l query '
query($q: String!, $endCursor: String) {
  search(type: ISSUE_ADVANCED, query: $q, first: 50, after: $endCursor) {
    pageInfo { hasNextPage endCursor }
    nodes {
      ... on PullRequest {
        number title url isDraft createdAt reviewDecision
        repository { nameWithOwner isArchived }
        author { login }
        reviewRequests(first: 20) {
          nodes { requestedReviewer { __typename ... on User { login } } }
        }
        reviews(last: 50) {
          nodes { author { login } state submittedAt }
        }
        timelineItems(last: 100, itemTypes: [REVIEW_REQUESTED_EVENT, REVIEW_REQUEST_REMOVED_EVENT, PULL_REQUEST_COMMIT, HEAD_REF_FORCE_PUSHED_EVENT]) {
          nodes {
            __typename
            ... on ReviewRequestedEvent { createdAt requestedReviewer { ... on User { login } } }
            ... on ReviewRequestRemovedEvent { createdAt requestedReviewer { ... on User { login } } }
            ... on PullRequestCommit { commit { committedDate } }
            ... on HeadRefForcePushedEvent { createdAt }
          }
        }
      }
    }
  }
}'

    # Classification, per PR:
    #   Missing Reviewer: none of us has been asked to review, or has reviewed.
    #   Review Pending: a review is requested (or re-requested) from one of us and not yet delivered.
    #   Likely Needs Re-Review: one of us was asked, reviewed, is still on the PR, and commits
    #     have been pushed since.
    # Severity: Missing is BLOCKED; otherwise ATTN after 4h and BLOCKED after 24h.
    set -l prog '
def iso: sub("\\\\.[0-9]+Z$"; "Z") | fromdateiso8601;
def age($t): now - $t;
def state($a): if $a >= 86400 then "BLOCKED" elif $a >= 14400 then "ATTN" else "OK" end;
def fmt($a):
  ($a / 60 | floor) as $m
  | ($m / 1440 | floor) as $d | (($m % 1440) / 60 | floor) as $h | ($m % 60) as $mm
  | (if $d > 0 then "\($d)d" else "" end)
    + (if $d > 0 or $h > 0 then "\($h)h" else "" end)
    + "\($mm)m";
def who($l):
  ($l | map("@" + .)) as $w
  | if ($w | length) < 2 then ($w | join(""))
    else ($w[:-1] | join(", ")) + " and " + $w[-1] end;
def latest(f): map(f) | max;

[ .[] | .data.search.nodes[]
  | select(.repository.isArchived | not) | .repository.nameWithOwner as $repo
  | select(.isDraft | not)
  | .author.login as $author
  | select($team | index($author))
  | . as $pr
  | (.timelineItems.nodes) as $ev
  | ([ $ev[] | select(.__typename == "PullRequestCommit") | .commit.committedDate | iso ]
     + [ $ev[] | select(.__typename == "HeadRefForcePushedEvent") | .createdAt | iso ]
     | max) as $push
  | (.createdAt | iso) as $created
  | ([ $push, $created ] | map(select(. != null)) | max) as $changed
  | ($push // $created) as $lastpush
  | ([ .reviewRequests.nodes[].requestedReviewer | select(.__typename == "User") | .login
       | . as $l | select($l != $author and ($team | index($l))) ]) as $pending
  | ([ $pending[] as $r | { login: $r, at: ([ $ev[] | select(.__typename == "ReviewRequestedEvent" and .requestedReviewer.login == $r) | .createdAt | iso ] | max // $created) } ]) as $requests
  # Reviewers of ours who were asked, are not currently asked, and did review.
  | ([ $team[] | select(. != $author) as $r
       | select(($pending | index($r)) | not)
       | ([ $ev[] | select(.requestedReviewer.login == $r and (.__typename == "ReviewRequestedEvent" or .__typename == "ReviewRequestRemovedEvent")) ] | last) as $lastreq
       | ([ $pr.reviews.nodes[] | select(.author.login == $r and .submittedAt != null) | .submittedAt | iso ] | max) as $reviewed
       | { login: $r, asked: ($lastreq != null and $lastreq.__typename == "ReviewRequestedEvent"), reviewed: $reviewed } ]) as $others
  | ([ $others[] | select(.asked and .reviewed != null and .reviewed < $lastpush) | .login ]) as $stale
  | ([ $others[] | select(.asked or .reviewed != null) ] | length) as $involved
  | { repo: $repo, number: $pr.number, title: $pr.title, url: $pr.url, author: $author } as $base
  | (if ($pending | length) > 0 then
       [ ($base + { cat: "Review Pending", reviewers: $pending, age: age([ $requests[].at ] | min) }) ] else [] end)
    + (if ($stale | length) > 0 then
       [ ($base + { cat: "Likely Needs Re-Review", reviewers: $stale, age: age($lastpush) }) ] else [] end)
    + (if ($pending | length) == 0 and $involved == 0 then
       [ ($base + { cat: "Missing Reviewer", reviewers: [], age: age($changed), blocked: true }) ] else [] end)
  | .[]
  | .state = (if .blocked then "BLOCKED" else state(.age) end)
] as $entries

| def bullet:
    "\(.state): @\(.author)\u0027s PR \(.repo)#\(.number) [\(.title)](\(.url))"
    + (if (.reviewers | length) > 0 then " assigned to \(who(.reviewers))" else "" end)
    + " • \(fmt(.age))";
  def order: sort_by([ ({"Missing Reviewer": 0, "Review Pending": 1, "Likely Needs Re-Review": 2}[.cat]), -.age ]);
  def section($title; $note; $items):
    "## \($title)\n" + (if $note != "" then "\($note)\n\n" else "" end)
    + (if ($items | length) == 0 then "_None._\n" else ($items | map("- " + bullet) | join("\n")) + "\n" end);
  if $by == "author" then
    [ $entries[] | { g: .author, e: . } ]
    | group_by(.g) | sort_by(.[0].g | ascii_downcase)
    | map("## @\(.[0].g)\n" + ([ .[].e ] | order | map("- " + bullet) | join("\n")) + "\n")
    | join("\n")
  elif $by == "reviewer" then
    [ $entries[] | . as $e | (if (.reviewers | length) == 0 then ["Unassigned"] else .reviewers end)[] | { g: ., e: $e } ]
    | group_by(.g) | sort_by(.[0].g == "Unassigned", (.[0].g | ascii_downcase))
    | map((.[0].g | if . == "Unassigned" then "Unassigned" else "@" + . end) as $h
        | "## \($h)\n" + ([ .[].e ] | order | map("- " + bullet) | join("\n")) + "\n")
    | join("\n")
  else
    [ section("Missing Reviewer"; ""; $entries | map(select(.cat == "Missing Reviewer")) | sort_by(-.age)),
      section("Review Pending"; "_ordered from longest-pending to least_"; $entries | map(select(.cat == "Review Pending")) | sort_by(-.age)),
      section("Likely Needs Re-Review"; "_ordered from longest-pending to least_"; $entries | map(select(.cat == "Likely Needs Re-Review")) | sort_by(-.age)) ]
    | join("\n")
  end
'

    gh api graphql --paginate --slurp -f q=$search -f query=$query \
        | jq -r --arg by $by --argjson team (printf '%s\n' $team | jq -R . | jq -sc .) $prog
end
