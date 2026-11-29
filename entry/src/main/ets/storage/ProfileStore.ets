import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { ProxyProfile } from '../model/ProxyProfile';

const PREFERENCES_NAME: string = 'v2rayhos_profiles';
const PROFILES_KEY: string = 'profiles';
const SELECTED_PROFILE_KEY: string = 'selected_profile_id';
const SUBSCRIPTION_URL_KEY: string = 'subscription_url';

export interface StoredProfiles {
  profiles: ProxyProfile[];
  selectedProfileId: string;
}

export class ProfileStore {
  static async load(context: common.Context): Promise<StoredProfiles> {
    try {
      const store = await preferences.getPreferences(context, PREFERENCES_NAME);
      const rawProfiles = (await store.get(PROFILES_KEY, '')).toString();
      const selectedProfileId = (await store.get(SELECTED_PROFILE_KEY, '')).toString();

      if (rawProfiles.length === 0) {
        return { profiles: [], selectedProfileId: '' };
      }

      const parsedProfiles = JSON.parse(rawProfiles) as ProxyProfile[];
      if (!Array.isArray(parsedProfiles)) {
        return { profiles: [], selectedProfileId: '' };
      }
      const profiles = parsedProfiles.filter((profile: ProxyProfile) => {
        return profile && profile.id && profile.shareLink;
      });
      return {
        profiles,
        selectedProfileId: ProfileStore.normalizeSelectedId(profiles, selectedProfileId)
      };
    } catch (error) {
      return { profiles: [], selectedProfileId: '' };
    }
  }

  static async save(context: common.Context, profiles: ProxyProfile[], selectedProfileId: string): Promise<void> {
    try {
      const store = await preferences.getPreferences(context, PREFERENCES_NAME);
      await store.put(PROFILES_KEY, JSON.stringify(profiles));
      await store.put(SELECTED_PROFILE_KEY, ProfileStore.normalizeSelectedId(profiles, selectedProfileId));
      await store.flush();
    } catch (error) {
    }
  }

  static async loadSubscriptionUrl(context: common.Context): Promise<string> {
    try {
      const store = await preferences.getPreferences(context, PREFERENCES_NAME);
      return (await store.get(SUBSCRIPTION_URL_KEY, '')).toString();
    } catch (error) {
      return '';
    }
  }

  static async saveSubscriptionUrl(context: common.Context, url: string): Promise<void> {
    try {
      const store = await preferences.getPreferences(context, PREFERENCES_NAME);
      await store.put(SUBSCRIPTION_URL_KEY, url);
      await store.flush();
    } catch (error) {
    }
  }

  private static normalizeSelectedId(profiles: ProxyProfile[], selectedProfileId: string): string {
    if (profiles.some((profile: ProxyProfile) => profile.id === selectedProfileId)) {
      return selectedProfileId;
    }
    if (profiles.length > 0) {
      return profiles[0].id;
    }
    return '';
  }
}
