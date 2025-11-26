/* eslint-disable no-undef */
/* eslint-disable no-console */
import Component from "@glimmer/component";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";
import I18n from "discourse-i18n";

export default class DraftByTagPublishButton extends Component {
  static shouldRender(outletArgs) {
    // console.log("outletArgs:", outletArgs);
    const topic = outletArgs?.topic;
    return topic?.is_draft_by_tag && topic?.can_publish_draft_by_tag;
  }

  get topic() {
    return this.args.outletArgs?.topic;
  }

  get showButton() {
    const topic = this.topic;
    return topic?.is_draft_by_tag && topic?.can_publish_draft_by_tag;
  }

  @action
  publish() {
    const topic = this.topic || this.args.outletArgs?.topic;
    if (!topic) {
      return;
    }

    ajax(`/draft-by-tag/publish/${topic.id}`, {
      type: "PUT",
    })
      .then(async (json) => {
        const tv = json.topic_view;
        if (tv && tv.slug && tv.id) {
          window.location = `/t/${tv.slug}/${tv.id}`;
        } else {
          bootbox.alert(I18n("draft_by_tag.publish_failed"));
        }
      })
      .catch(() => {
        bootbox.alert(I18n("draft_by_tag.publish_failed"));
      });
  }
}
