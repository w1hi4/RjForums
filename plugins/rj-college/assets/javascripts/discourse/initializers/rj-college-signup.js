import { withPluginApi } from "discourse/lib/plugin-api";
import {
  clearPendingRollNumber,
  getPendingRollNumber,
} from "../lib/rj-college-state";

export default {
  name: "rj-college-signup",

  initialize(container) {
    const siteSettings = container.lookup("service:site-settings");
    if (!siteSettings.rj_college_enabled) {
      return;
    }

    withPluginApi((api) => {
      // Attach the entered college roll number to POST /u without editing Discourse core
      api.registerBehaviorTransformer(
        "create-account",
        ({ next, context }) => {
          const rollNumber = getPendingRollNumber();
          if (rollNumber) {
            context.data.rj_college_roll_number = rollNumber;
          }

          return next().finally(() => {
            clearPendingRollNumber();
          });
        }
      );
    });
  },
};
