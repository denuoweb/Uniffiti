export function normalizeArtistName(value: string): string {
  return value.trim().replace(/\s+/g, " ").toUpperCase();
}

export function deterministicColorToken(nameNormalized: string): string {
  let hash = 0;
  for (let i = 0; i < nameNormalized.length; i += 1) {
    hash = (hash << 5) - hash + nameNormalized.charCodeAt(i);
    hash |= 0;
  }
  const hue = Math.abs(hash) % 360;
  return `hsl(${hue},70%,45%)`;
}

export function extractEmailDomain(email: string): string {
  const atIndex = email.lastIndexOf("@");
  if (atIndex < 0 || atIndex === email.length - 1) {
    throw new Error("Invalid email address");
  }
  return email.slice(atIndex + 1).toLowerCase();
}
