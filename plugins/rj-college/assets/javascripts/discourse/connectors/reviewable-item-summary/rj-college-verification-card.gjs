import Component from "@glimmer/component";
import { i18n } from "discourse-i18n";

const STATUS_KEYS = {
  matched: "rj_college.review.status_matched",
  matched_email: "rj_college.review.status_matched_email",
  matched_roll_only: "rj_college.review.status_matched_roll_only",
  email_mismatch: "rj_college.review.status_email_mismatch",
  already_claimed: "rj_college.review.status_already_claimed",
  not_found: "rj_college.review.status_not_found",
  not_provided: "rj_college.review.status_not_provided",
};

export default class RjCollegeVerificationCard extends Component {
  get verification() {
    // Only serialized by the server for admins (non-admins never receive this field)
    return this.args.outletArgs?.reviewable?.rj_college_verification;
  }

  get statusLabel() {
    const status = this.verification?.status || "not_provided";
    return i18n(STATUS_KEYS[status] || STATUS_KEYS.not_provided);
  }

  get badgeClass() {
    const status = this.verification?.status;
    if (
      status === "matched" ||
      status === "matched_email" ||
      status === "matched_roll_only"
    ) {
      return "rj-college-badge --matched";
    }
    if (status === "email_mismatch" || status === "already_claimed") {
      return "rj-college-badge --warning";
    }
    return "rj-college-badge --error";
  }

  <template>
    {{#if this.verification}}
      <div class="rj-college-review-card">
        <div class="rj-college-review-card__title">
          {{i18n "rj_college.review.heading"}}
        </div>

        <dl class="rj-college-review-card__grid">
          <dt>{{i18n "rj_college.review.college_email"}}</dt>
          <dd>
            <strong>{{this.verification.college_email}}</strong>
            {{#if this.verification.email_domain_valid}}
              <span class="rj-college-badge --matched">
                {{i18n "rj_college.review.domain_ok"}}
              </span>
            {{else}}
              <span class="rj-college-badge --error">
                {{i18n "rj_college.review.domain_invalid"}}
              </span>
            {{/if}}
          </dd>

          {{#if this.verification.roll_number}}
            <dt>{{i18n "rj_college.review.roll_number"}}</dt>
            <dd><code>{{this.verification.roll_number}}</code></dd>
          {{else if this.verification.csv_roll_number}}
            <dt>{{i18n "rj_college.review.csv_roll_number"}}</dt>
            <dd><code>{{this.verification.csv_roll_number}}</code></dd>
          {{/if}}

          <dt>{{i18n "rj_college.review.status"}}</dt>
          <dd>
            <span class={{this.badgeClass}}>{{this.statusLabel}}</span>
          </dd>

          {{#if this.verification.course}}
            <dt>{{i18n "rj_college.review.course"}}</dt>
            <dd>{{this.verification.course}}</dd>
          {{/if}}

          {{#if this.verification.expected_email}}
            <dt>{{i18n "rj_college.review.csv_email"}}</dt>
            <dd>{{this.verification.expected_email}}</dd>
          {{/if}}
        </dl>

        <p class="rj-college-review-card__reminder">
          {{i18n "rj_college.review.reminder"}}
        </p>
      </div>
    {{/if}}
  </template>
}
