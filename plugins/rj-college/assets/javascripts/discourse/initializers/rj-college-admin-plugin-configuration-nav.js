import { withPluginApi } from "discourse/lib/plugin-api";

const PLUGIN_ID = "rj-college";

export default {
  name: "rj-college-admin-plugin-configuration-nav",

  initialize(container) {
    const currentUser = container.lookup("service:current-user");
    if (!currentUser?.admin) {
      return;
    }

    withPluginApi((api) => {
      api.setAdminPluginIcon(PLUGIN_ID, "id-card");
      api.addAdminPluginConfigurationNav(PLUGIN_ID, [
        {
          label: "rj_college.admin.roster_tab",
          route: "adminPlugins.show.rj-college-roster",
          description: "rj_college.admin.roster_tab_description",
        },
      ]);
    });
  },
};
