export const ErrorCodes = {
  UNAUTHORIZED: "unauthorized",
  TENANT_MISMATCH: "tenant-mismatch",
  DEVICE_NOT_REGISTERED: "device-not-registered",
  INVALID_ACCURACY: "invalid-accuracy",
  UNSUPPORTED_TRANSITION: "unsupported-transition",
  SUBSCRIPTION_INACTIVE: "subscription-inactive",
  INVALID_UNIVERSITY: "invalid-university",
  NOT_FOUND: "not-found"
} as const;

export type ErrorCode = (typeof ErrorCodes)[keyof typeof ErrorCodes];
