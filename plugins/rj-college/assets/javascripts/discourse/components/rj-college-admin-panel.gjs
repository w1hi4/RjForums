import { tracked } from "@glimmer/tracking";
import Component from "@glimmer/component";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { i18n } from "discourse-i18n";

export default class RjCollegeAdminPanel extends Component {
  @service dialog;

  @tracked roster = this.args.roster || [];
  @tracked verifications = this.args.verifications || [];
  @tracked selectedFile = null;
  @tracked uploading = false;
  @tracked importSummary = null;
  @tracked importErrors = [];

  @action
  onFileChange(event) {
    this.selectedFile = event.target.files?.[0] || null;
  }

  @action
  async uploadCsv(event) {
    event.preventDefault();
    if (!this.selectedFile) {
      return;
    }

    this.uploading = true;
    this.importSummary = null;
    this.importErrors = [];

    const formData = new FormData();
    formData.append("file", this.selectedFile);

    try {
      const result = await ajax("/admin/plugins/rj-college/import.json", {
        type: "POST",
        data: formData,
        processData: false,
        contentType: false,
      });

      this.roster = result.roster || [];
      this.importSummary = i18n("rj_college.admin.import_summary", {
        imported: result.imported,
        updated: result.updated,
        skipped: result.skipped,
      });
      this.importErrors = result.errors || [];
      this.selectedFile = null;
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.uploading = false;
    }
  }

  @action
  async deleteEntry(entry) {
    const confirmed = await this.dialog.confirm(
      i18n("rj_college.admin.confirm_delete", { roll: entry.roll_number })
    );
    if (!confirmed) {
      return;
    }

    try {
      await ajax(`/admin/plugins/rj-college/roster/${entry.id}.json`, {
        type: "DELETE",
      });
      this.roster = this.roster.filter((item) => item.id !== entry.id);
    } catch (error) {
      popupAjaxError(error);
    }
  }

  <template>
    <div class="rj-college-admin">
      <div class="rj-college-admin__header">
        <div>
          <h2>{{i18n "rj_college.admin.heading"}}</h2>
          <p class="rj-college-admin__subtitle">
            {{i18n "rj_college.admin.subtitle"}}
          </p>
        </div>
        <a
          href="/review?type=ReviewableUser"
          class="btn btn-primary rj-college-admin__review-btn"
        >
          {{i18n "rj_college.admin.review_queue_link"}}
        </a>
      </div>

      <section class="rj-college-admin__card">
        <h3>{{i18n "rj_college.admin.upload_title"}}</h3>
        <p>{{i18n "rj_college.admin.upload_hint"}}</p>
        <form class="rj-college-upload-form" {{on "submit" this.uploadCsv}}>
          <input
            type="file"
            accept=".csv,text/csv"
            required
            {{on "change" this.onFileChange}}
          />
          <button
            type="submit"
            class="btn btn-primary"
            disabled={{this.uploading}}
          >
            {{#if this.uploading}}
              {{i18n "rj_college.admin.uploading"}}
            {{else}}
              {{i18n "rj_college.admin.upload_button"}}
            {{/if}}
          </button>
        </form>

        {{#if this.importSummary}}
          <div class="rj-college-alert --success">{{this.importSummary}}</div>
        {{/if}}

        {{#if this.importErrors.length}}
          <ul class="rj-college-alert --warning">
            {{#each this.importErrors as |err|}}
              <li>{{err}}</li>
            {{/each}}
          </ul>
        {{/if}}
      </section>

      <section class="rj-college-admin__card">
        <h3>{{i18n "rj_college.admin.roster_title"}} ({{this.roster.length}})</h3>
        {{#if this.roster.length}}
          <table class="rj-college-table">
            <thead>
              <tr>
                <th>{{i18n "rj_college.admin.col_roll"}}</th>
                <th>{{i18n "rj_college.admin.col_course"}}</th>
                <th>{{i18n "rj_college.admin.col_email"}}</th>
                <th>{{i18n "rj_college.admin.col_status"}}</th>
                <th>{{i18n "rj_college.admin.col_user"}}</th>
                <th>{{i18n "rj_college.admin.col_actions"}}</th>
              </tr>
            </thead>
            <tbody>
              {{#each this.roster as |entry|}}
                <tr>
                  <td><code>{{entry.roll_number}}</code></td>
                  <td>{{entry.course}}</td>
                  <td>{{if entry.email entry.email "—"}}</td>
                  <td>
                    {{#if entry.claimed}}
                      <span class="rj-college-badge --matched">
                        {{i18n "rj_college.admin.claimed"}}
                      </span>
                    {{else}}
                      <span class="rj-college-badge --neutral">
                        {{i18n "rj_college.admin.unclaimed"}}
                      </span>
                    {{/if}}
                  </td>
                  <td>{{if entry.username entry.username "—"}}</td>
                  <td>
                    {{#unless entry.claimed}}
                      <button
                        type="button"
                        class="btn btn-danger btn-small"
                        {{on "click" (fn this.deleteEntry entry)}}
                      >
                        {{i18n "rj_college.admin.delete_entry"}}
                      </button>
                    {{/unless}}
                  </td>
                </tr>
              {{/each}}
            </tbody>
          </table>
        {{else}}
          <p>{{i18n "rj_college.admin.empty_roster"}}</p>
        {{/if}}
      </section>

      <section class="rj-college-admin__card">
        <h3>
          {{i18n "rj_college.admin.verifications_title"}}
          ({{this.verifications.length}})
        </h3>
        {{#if this.verifications.length}}
          <table class="rj-college-table">
            <thead>
              <tr>
                <th>{{i18n "rj_college.admin.col_user"}}</th>
                <th>{{i18n "rj_college.admin.col_roll"}}</th>
                <th>{{i18n "rj_college.admin.col_email"}}</th>
                <th>{{i18n "rj_college.admin.col_status"}}</th>
              </tr>
            </thead>
            <tbody>
              {{#each this.verifications as |v|}}
                <tr>
                  <td>{{if v.username v.username v.user_id}}</td>
                  <td><code>{{v.entered_roll_number}}</code></td>
                  <td>{{v.entered_email}}</td>
                  <td><code>{{v.status}}</code></td>
                </tr>
              {{/each}}
            </tbody>
          </table>
        {{else}}
          <p>{{i18n "rj_college.admin.empty_verifications"}}</p>
        {{/if}}
      </section>
    </div>
  </template>
}
