module PostSeriesLinks
  # Links together posts in a series, i.e. posts whose titles or URLs differ only by a trailing number:
  # - by title, e.g. 'how to tell a story', 'how to tell a story #2', 'how to tell a story #3'
  # - by URL, e.g. /2025, /2025-2, /2025-3
  #
  # A URL series takes over the title series it fully contains, e.g. /2025 ('what I am doing in 2025')
  # joins /2025-2 ('what I did in 2025') and /2025-3 ('what I did in 2025 #2').
  # But a URL series that would split up a title series is ignored, so the title series stays intact.
  class PostSeriesLinksGenerator < Jekyll::Generator
    safe true

    def generate(site)
      posts = site.posts.docs
      all_series = series_by_title(posts)

      series_by_url(posts).each do |url_series|
        url_series_posts = url_series[:posts].values
        overlapping = all_series.select { |series| (series[:posts].values & url_series_posts).any? }
        next unless overlapping.all? { |series| (series[:posts].values - url_series_posts).empty? }

        all_series -= overlapping
        all_series << url_series
      end

      all_series.each do |series|
        posts_by_number = series[:posts]
        posts_by_number.each do |post_number, post|
          post.data['in_post_series'] = true
          post.data['number_in_series'] = post_number
          post.data['series_total'] = posts_by_number.size
          post.data['series_name'] = series[:name]
          post.data['prev_post_in_series'] = posts_by_number[post_number - 1]
          post.data['next_post_in_series'] = posts_by_number[post_number + 1]
        end
      end
    end

    private

    # e.g. 'how to tell a story #3' => series 'how to tell a story', number 3
    # e.g. 'how to tell a story' => series 'how to tell a story', number 1
    def series_by_title(posts)
      group_into_series(posts) do |post|
        match_data = post.data['title'].match(/^(.*?)(?:\s*#(\d+))?\s*$/)
        [match_data[1].strip, match_data[2] ? match_data[2].to_i : 1]
      end.select { |series| series[:posts].size > 1 }
    end

    # e.g. /2025-3 => series /2025, number 3
    # e.g. /2025 => series /2025, number 1
    def series_by_url(posts)
      group_into_series(posts) do |post|
        match_data = post.url.chomp('/').delete_suffix('.html').match(/\A(.*?)(?:-(\d+))?\z/)
        [match_data[1], match_data[2] ? match_data[2].to_i : 1]
      end.map do |series|
        # Only count consecutive numbers from 1, so that e.g. /writing-2025 isn't post #2025 of /writing
        consecutive_numbers = (1..).take_while { |number| series[:posts].key?(number) }
        series.merge(posts: series[:posts].slice(*consecutive_numbers))
      end.select { |series| series[:posts].size > 1 }
    end

    def group_into_series(posts)
      posts_by_series = {}
      posts.each do |post|
        series_name, post_number = yield post
        posts_by_number = (posts_by_series[series_name] ||= {})

        if posts_by_number.key?(post_number)
          error_message = <<~ERROR
            There should only be one post per series #number but found two:
            1) #{post.data['title']} (#{post.url})
            2) #{posts_by_number[post_number].data['title']} (#{posts_by_number[post_number].url})
          ERROR
          raise error_message
        end

        posts_by_number[post_number] = post
      end

      posts_by_series.map { |series_name, posts_by_number| {name: series_name, posts: posts_by_number} }
    end
  end
end
