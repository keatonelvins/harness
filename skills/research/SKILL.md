---
name: "research"
description: "Search habits and source recipes (exa, Hacker News, GitHub, X) for questions that need several sources: what exists, what people are saying, A vs B, prior art. Not for a single lookup or a URL you already have."
---

# Research

- Cite the source that owns a claim (docs, the repo, the author's own post), not a write-up of it. "Best X" pages, "X vs Y" pages and X listicles are mostly marketing, so open what they point to.
- Read the best hits in full before concluding, then search again with the terms they use.
- If exa misses twice, try WebSearch, which uses a different index, before rephrasing a third time.
- Cite only URLs a tool returned. A blocked, empty or failed source means "not checked", never "nobody's talking about it". End your answer with what you checked and what you couldn't.

## Hacker News

```sh
curl -s "https://hn.algolia.com/api/v1/search?query=$(jq -rn --arg q 'QUERY' '$q|@uri')&tags=story&hitsPerPage=10" \
  | jq -r '.hits[] | "\(.points)\t\(.num_comments)\t\(.created_at[:10])\t\(.title)\thttps://news.ycombinator.com/item?id=\(.objectID)"'
```
- `tags=comment` searches comments, which is where the opinions are. Comment hits have `story_title` and HTML `comment_text` instead of `title`, `points` and `num_comments`.
- For recent posts only, add `&numericFilters=created_at_i%3E$(date -v-30d +%s)`.
- For a whole thread: `curl -s https://hn.algolia.com/api/v1/items/ID`.
- Short terms match as prefixes ("exa" matched "example"), so search a phrase.

## GitHub

- `gh search code TERM --filename FILE` finds prior art inside config files, e.g. `--filename SKILL.md`.
- `gh search issues QUERY --repo OWNER/REPO` shows where a tool actually breaks.
- To read a file without cloning: `gh api -H 'Accept: application/vnd.github.raw' repos/OWNER/REPO/contents/PATH`.

## X

Two indexes; pick by age:
- Any age, the posts that got traction: WebSearch with `allowed_domains: ["x.com"]`. Titles carry the author and text but no date, and it misses about the last day (`extended` doesn't help). Skip `x.com/i/trending/…` pages (X's AI summaries) and aggregator accounts.
- The last 7 days, every post, dated: the official API through `xurl`, already signed in. It matches bare keywords, so add context terms or `from:`. $0.005 per post returned; keep `max_results` at 10-20 (minimum 10).
```sh
q=$(jq -rn --arg q '"exact phrase" more words -is:retweet -is:reply lang:en' '$q|@uri')
xurl --auth app "/2/tweets/search/recent?query=$q&max_results=10&sort_order=relevancy&tweet.fields=created_at,public_metrics" \
  | jq -r 'if .data then .data[] | "\(.created_at[:10])\t♥\(.public_metrics.like_count) 💬\(.public_metrics.reply_count)\t\(.text | gsub("\\s+";" "))\thttps://x.com/i/status/\(.id)" else (.errors // .detail // .meta // .) end'
```
- Drop `sort_order=relevancy` to get the newest posts first.
- Results leave out the author. For a post worth citing, get the handle for free with `curl -s https://api.fxtwitter.com/status/ID | jq -r .tweet.author.screen_name`. Adding `expansions=author_id` bills $0.010 per author, which triples the cost.
- `from:handle` finds someone's own posts, and `conversation_id:ID` finds the replies to a post (drop `-is:reply` and `lang:en` for that).

## Skills

`curl -sG --data-urlencode 'q=QUERY' https://skills.sh/api/search | jq -r '.skills[] | "\(.installs)\t\(.id)"'`. Copies of popular skills inflate the install counts.
