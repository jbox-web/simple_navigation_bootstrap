# frozen_string_literal: true

module SimpleNavigationBootstrap
  class RenderedItem
    extend Forwardable

    attr_reader :renderer

    def_delegators :renderer, :link_to, :content_tag, :include_sub_navigation?, :render_sub_navigation_for

    # Bootstrap-specific option keys consumed by this renderer. They drive the
    # rendering but must NOT be emitted as HTML attributes on the <li> tag.
    BOOTSTRAP_OPTION_KEYS = %i[navbar_text divider header split skip_caret].freeze

    def initialize(renderer, item, level, bootstrap_version) # rubocop:disable Metrics/MethodLength
      @renderer = renderer
      @item     = item
      @level    = level
      @bootstrap_version = bootstrap_version

      html_options  = item.html_options
      @navbar_text  = html_options.fetch(:navbar_text, nil)
      @divider      = html_options.fetch(:divider, false)
      @header       = html_options.fetch(:header, false)
      @split        = html_options.fetch(:split, false)
      @skip_caret   = html_options.fetch(:skip_caret, false)
      # Strip the bootstrap-only keys so they don't leak as HTML attributes.
      # 'except' also returns a copy, so we no longer mutate the item's config hash.
      @options      = html_options.except(*BOOTSTRAP_OPTION_KEYS)
      # Copied for the same reason: the renderers build ':class' in place, and a
      # host application usually hands the very same hash — often a frozen
      # constant — to every item. Without the copy, each item inherits the
      # classes added for the previous one.
      @link_options = (@item.link_html_options || {}).dup
    end


    def to_s
      if navbar_text
        li_text
      elsif divider
        li_divider
      elsif header && (level != 1)
        li_header
      else
        li_link
      end
    end


    private


      attr_reader :item, :level, :bootstrap_version, :options, :navbar_text, :divider,
                  :header, :split, :skip_caret, :link_options

      def li_text
        content_tag(:li, content_tag(:p, item.name, class: 'navbar-text'), options)
      end


      def li_divider
        css_class = level == 1 ? 'divider-vertical' : 'divider'
        options[:class] = [options[:class], css_class].flatten.compact.join(' ')
        content_tag(:li, '', options)
      end


      def li_header
        css_class = bootstrap_version == 3 ? 'dropdown-header' : 'nav-header'
        options[:class] = [options[:class], css_class].flatten.compact.join(' ')
        content_tag(:li, item.name, options)
      end


      def li_link # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
        if include_sub_navigation?(item)
          if level == 1
            if split
              splitted_simple_part + splitted_dropdown_part
            else
              # Build the toggle label in a SafeBuffer: a plain-string name is
              # escaped, while an already-safe name (e.g. the icon markup from a
              # name Hash) and the caret are kept as-is. Marking the whole thing
              # html_safe blindly would let raw HTML in a string label through.
              content = ''.html_safe
              content << item.name
              content << ' ' << caret unless skip_caret
              dropdown_part(content)
            end
          else
            content_tag(:li, dropdown_submenu_link, options)
          end
        else
          content_tag(:li, simple_link, options)
        end
      end


      def splitted_simple_part
        main_li_options = options.dup
        main_li_options[:class] = [main_li_options[:class], 'dropdown-split-left'].flatten.compact.join(' ')
        content_tag(:li, simple_link, main_li_options)
      end


      def splitted_dropdown_part # rubocop:disable Metrics/AbcSize
        item.sub_navigation.dom_class = [item.sub_navigation.dom_class, 'pull-right'].flatten.compact.join(' ')
        options[:id] = nil
        options[:class] = [options[:class], 'dropdown-split-right'].flatten.compact.join(' ')
        dropdown_part(caret)
      end


      def dropdown_part(name) # rubocop:disable Metrics/AbcSize
        options[:class] = [options[:class], 'dropdown'].flatten.compact.join(' ')
        link_options[:class] = [link_options[:class], 'dropdown-toggle'].flatten.compact.join(' ')
        link_options[:'data-toggle'] = 'dropdown'
        link_options[:'data-target'] = '#'

        content = link_to(name, '#', link_options) + render_sub_navigation_for(item)
        content_tag(:li, content, options)
      end


      def caret
        content_tag(:b, '', class: 'caret')
      end


      def dropdown_submenu_link
        options[:class] = [options[:class], 'dropdown-submenu'].flatten.compact.join(' ')
        simple_link + render_sub_navigation_for(item)
      end


      def simple_link
        link_options[:method] ||= item.method
        url = item.url || '#'
        link_to(item.name, url, link_options)
      end

  end
end
