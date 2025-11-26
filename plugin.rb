# frozen_string_literal: true

# name: discourse-draft-by-tag
# about: Treat topics tagged with a special tag as drafts (visible only to creator and staff), with a Publish button
# version: 0.2
# authors: Shaurya-Jha + ChatGPT
# url: soon

# enabled_site_setting :draft_by_tag_enabled rescue nil

module ::DraftByTag
  # Change this if you want a different tag name
  TAG = "draft-thread"
end

after_initialize do
  # ------------------------------------
  # Guardian: visibility rules
  # If a topic has the draft tag:
  #   - only staff + topic owner can see it
  # ------------------------------------
  Guardian.prepend(
    Module.new do
      def can_see_topic?(topic)
        base = super(topic)
        return base unless topic.is_a?(::Topic)

        # Check if topic has the draft tag
        if topic.tags&.any? { |t| t.name == ::DraftByTag::TAG }
          # If normal permissions already deny, respect that
          return false unless base
          # Staff can always see
          return true if is_staff?
          # Anonymous users cannot see drafts
          return false unless user

          # Only topic owner can see it
          return topic.user_id == user.id
        end

        base
      end
    end
  )

  # ------------------------------------
  # TopicQuery: hide draft topics from default lists for non-staff
  # ------------------------------------
  ::TopicQuery.prepend(
    Module.new do
      def default_results(options = {})
        results = super(options)

        # Staff can see everything, including drafts
        return results if @guardian&.is_staff?

        # Everyone else: hide topics with the draft tag
        results.where(<<~SQL, tag_name: ::DraftByTag::TAG)
          NOT EXISTS (
            SELECT 1
            FROM topic_tags tt
            JOIN tags t ON t.id = tt.tag_id
            WHERE tt.topic_id = topics.id
              AND t.name = :tag_name
          )
        SQL
      end
    end
  )

  # ------------------------------------
  # Controller: publish draft -> public topic (remove the draft tag)
  # ------------------------------------
  class ::DraftByTagController < ::ApplicationController
    requires_login

    def publish
      topic = Topic.find(params[:id])

      guardian.ensure_can_see!(topic)

      # Topic must currently be a draft
      unless topic.tags&.any? { |t| t.name == ::DraftByTag::TAG }
        raise Discourse::InvalidAccess
      end

      # Only staff or topic owner can publish
      unless guardian.is_staff? || topic.user_id == current_user.id
        raise Discourse::InvalidAccess
      end

      # Remove the draft tag
      tag = Tag.find_by(name: ::DraftByTag::TAG)
      if tag
        TopicTag.where(topic_id: topic.id, tag_id: tag.id).destroy_all
      end

      topic.reload

      topic_view = TopicView.new(topic.id, current_user)
      render_serialized(topic_view, TopicViewSerializer, root: "topic_view")
    end
  end

  # ------------------------------------
  # Route for publish action
  # ------------------------------------
  Discourse::Application.routes.append do
    put "/draft-by-tag/publish/:id" => "draft_by_tag#publish"
  end

  # ------------------------------------
  # Serializer helpers for frontend
  # ------------------------------------
  add_to_serializer(:topic_view, :is_draft_by_tag) do
    object.topic.tags&.any? { |t| t.name == ::DraftByTag::TAG }
  end

  add_to_serializer(:topic_view, :can_publish_draft_by_tag) do
    user = scope.user
    topic = object.topic

    draft = topic.tags&.any? { |t| t.name == ::DraftByTag::TAG }
    user && draft && (scope.is_staff? || topic.user_id == user.id)
  end
end
