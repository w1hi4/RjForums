// Simple in-memory holder for the roll number entered on the signup form.
// Cleared automatically after account creation succeeds or fails.
let pendingRollNumber = "";

export function getPendingRollNumber() {
  return pendingRollNumber;
}

export function setPendingRollNumber(value) {
  pendingRollNumber = (value || "").trim().toUpperCase();
}

export function clearPendingRollNumber() {
  pendingRollNumber = "";
}
