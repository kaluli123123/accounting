import {createHash} from "node:crypto";

import {initializeApp} from "firebase-admin/app";
import {getAuth} from "firebase-admin/auth";
import {getFirestore} from "firebase-admin/firestore";
import {logger} from "firebase-functions/logger";
import {defineSecret} from "firebase-functions/params";
import {HttpsError, onCall} from "firebase-functions/v2/https";

initializeApp();

const WECHAT_APP_ID = defineSecret("WECHAT_APP_ID");
const WECHAT_APP_SECRET = defineSecret("WECHAT_APP_SECRET");
const WECHAT_PRODUCTION_ENDPOINT =
  "https://api.weixin.qq.com/sns/oauth2/access_token";
const CODE_PATTERN = /^[A-Za-z0-9_-]{6,256}$/;

interface MintWeChatRequest {
  code?: unknown;
  preserveUid?: unknown;
}

interface WeChatTokenResponse {
  openid?: unknown;
  unionid?: unknown;
  errcode?: unknown;
  errmsg?: unknown;
}

/**
 * Exchanges a short-lived WeChat authorization code and returns a Firebase
 * custom token. App Check is mandatory; account mappings are transactional.
 */
export const mintWeChatCustomToken = onCall<MintWeChatRequest>(
  {
    enforceAppCheck: true,
    secrets: [WECHAT_APP_ID, WECHAT_APP_SECRET],
    timeoutSeconds: 15,
  },
  async (request): Promise<{customToken: string}> => {
    const code = normalizeCode(request.data?.code);
    const preserveUid = normalizeOptionalUid(request.data?.preserveUid);
    if (preserveUid !== null && request.auth?.uid !== preserveUid) {
      throw new HttpsError(
        "permission-denied",
        "The requested UID does not match the authenticated caller.",
      );
    }

    const identity = await exchangeWeChatCode(code);
    const identityKey = createHash("sha256")
      .update(`${WECHAT_APP_ID.value()}:${identity}`)
      .digest("hex");
    const mappingReference = getFirestore()
      .collection("wechatIdentities")
      .doc(identityKey);
    const uid = await getFirestore().runTransaction(async (transaction) => {
      const mapping = await transaction.get(mappingReference);
      const existingUid = mapping.data()?.uid;
      if (existingUid !== undefined && typeof existingUid !== "string") {
        throw new HttpsError(
          "internal",
          "The WeChat identity mapping is invalid.",
        );
      }
      if (
        preserveUid !== null &&
        existingUid !== undefined &&
        existingUid !== preserveUid
      ) {
        throw new HttpsError(
          "already-exists",
          "This WeChat identity belongs to another account.",
        );
      }
      const resolvedUid =
        preserveUid ?? existingUid ?? `wechat:${identityKey}`;
      if (existingUid === undefined) {
        transaction.create(mappingReference, {
          uid: resolvedUid,
          createdAt: new Date(),
        });
      }
      return resolvedUid;
    });

    const customToken = await getAuth().createCustomToken(uid, {
      signInProvider: "wechat",
    });
    return {customToken};
  },
);

function normalizeCode(value: unknown): string {
  if (typeof value !== "string") {
    throw new HttpsError("invalid-argument", "code must be a string.");
  }
  const code = value.trim();
  if (!CODE_PATTERN.test(code)) {
    throw new HttpsError(
      "invalid-argument",
      "code has an invalid format.",
    );
  }
  return code;
}

function normalizeOptionalUid(value: unknown): string | null {
  if (value === undefined || value === null) {
    return null;
  }
  if (
    typeof value !== "string" ||
    value.length === 0 ||
    value.length > 128
  ) {
    throw new HttpsError(
      "invalid-argument",
      "preserveUid has an invalid format.",
    );
  }
  return value;
}

async function exchangeWeChatCode(code: string): Promise<string> {
  const appId = WECHAT_APP_ID.value();
  const appSecret = WECHAT_APP_SECRET.value();
  if (appId.length === 0 || appSecret.length === 0) {
    throw new HttpsError(
      "failed-precondition",
      "WeChat credentials are not configured.",
    );
  }
  const endpoint = resolveWeChatEndpoint();
  endpoint.searchParams.set("appid", appId);
  endpoint.searchParams.set("secret", appSecret);
  endpoint.searchParams.set("code", code);
  endpoint.searchParams.set("grant_type", "authorization_code");

  let response: Response;
  try {
    response = await fetch(endpoint, {
      method: "GET",
      signal: AbortSignal.timeout(8_000),
    });
  } catch (error) {
    logger.warn("WeChat token exchange transport failed.", {
      error: error instanceof Error ? error.name : "unknown",
    });
    throw new HttpsError(
      "unavailable",
      "WeChat authorization is temporarily unavailable.",
    );
  }
  if (!response.ok) {
    logger.warn("WeChat token exchange returned an HTTP error.", {
      status: response.status,
    });
    throw new HttpsError(
      "unavailable",
      "WeChat authorization is temporarily unavailable.",
    );
  }

  const payload = (await response.json()) as WeChatTokenResponse;
  if (typeof payload.errcode === "number" && payload.errcode !== 0) {
    logger.info("WeChat rejected an authorization code.", {
      errcode: payload.errcode,
    });
    throw new HttpsError(
      "invalid-argument",
      "WeChat rejected the authorization code.",
    );
  }
  const identity =
    typeof payload.unionid === "string" && payload.unionid.length > 0
      ? payload.unionid
      : payload.openid;
  if (typeof identity !== "string" || identity.length === 0) {
    throw new HttpsError(
      "data-loss",
      "WeChat did not return a usable identity.",
    );
  }
  return identity;
}

function resolveWeChatEndpoint(): URL {
  if (process.env.FUNCTIONS_EMULATOR !== "true") {
    return new URL(WECHAT_PRODUCTION_ENDPOINT);
  }
  const override = process.env.WECHAT_OAUTH_ENDPOINT;
  if (override === undefined) {
    return new URL(WECHAT_PRODUCTION_ENDPOINT);
  }
  const endpoint = new URL(override);
  const isLoopback =
    endpoint.hostname === "127.0.0.1" ||
    endpoint.hostname === "localhost" ||
    endpoint.hostname === "::1";
  if (!isLoopback || endpoint.protocol !== "http:") {
    throw new HttpsError(
      "failed-precondition",
      "The emulator endpoint must be a loopback HTTP URL.",
    );
  }
  return endpoint;
}
