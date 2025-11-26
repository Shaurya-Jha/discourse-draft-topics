// assets/javascripts/discourse/components/draft-by-tag-composer-toggle.js
import Component from "@glimmer/component";
import { action } from "@ember/object";

const TAG = "draft-thread";

export default class DraftByTagComposerToggle extends Component {
  get composer() {
    // We’re going to pass @composer from the connector
    return this.args.composer || this.args.model || this.args.outletArgs?.composer;
  }

  get shouldShow() {
    const composer = this.composer;
    if (!composer) {
      return false;
    }

    // Only show for *new topics* (not replies / not editing existing topics)
    // Discourse usually sets action "createTopic" for new topics.
    if (composer.action && composer.action !== "createTopic") {
      return false;
    }

    if (composer.topic_id || composer.topicId) {
      // Editing existing topic; we let your Publish button handle publishing.
      return false;
    }

    // Only logged-in users (anon can't create topics anyway)
    const currentUser = this.args.currentUser || this.args.outletArgs?.currentUser;
    if (currentUser === null) {
      return false;
    }

    return true;
  }

  get isChecked() {
    const composer = this.composer;
    if (!composer) {
      return false;
    }

    let tags = composer.tags || [];

    // Normalize `tags` which can be strings or objects { name }
    tags = tags.map((t) => (typeof t === "object" && t !== null ? t.name : t));

    return tags.includes(TAG);
  }

  @action
  toggleDraft(event) {
    const composer = this.composer;
    if (!composer) {
      return;
    }

    const checked = event.target.checked;

    let tags = composer.tags || [];
    tags = tags.map((t) => (typeof t === "object" && t !== null ? t.name : t));

    if (checked) {
      if (!tags.includes(TAG)) {
        tags = tags.concat([TAG]);
      }
    } else {
      tags = tags.filter((t) => t !== TAG);
    }

    if (typeof composer.set === "function") {
      // Ember object
      composer.set("tags", tags);
    } else {
      composer.tags = tags;
    }

    // No need for custom fields – tags are autosaved by the composer already
  }
}
