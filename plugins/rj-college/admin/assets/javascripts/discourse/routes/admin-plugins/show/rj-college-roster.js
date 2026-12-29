import { ajax } from "discourse/lib/ajax";
import DiscourseRoute from "discourse/routes/discourse";

export default class AdminPluginsShowRjCollegeRosterRoute extends DiscourseRoute {
  async model() {
    const [rosterRes, verificationsRes] = await Promise.all([
      ajax("/admin/plugins/rj-college/roster.json"),
      ajax("/admin/plugins/rj-college/verifications.json"),
    ]);

    return {
      roster: rosterRes.roster || [],
      verifications: verificationsRes.verifications || [],
    };
  }
}
