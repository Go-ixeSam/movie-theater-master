#!/usr/bin/env node

/**
 * Simple commit message validator
 * Usage: node scripts/validate-commit.js "commit message"
 */

const validTypes = [
  'feat', 'fix', 'docs', 'style', 'refactor', 
  'test', 'chore', 'perf', 'ci', 'build', 'revert'
];

const validScopes = [
  'booking', 'payment', 'notification', 'infra',
  'database', 'api', 'auth', 'config', 'docker',
  'docs', 'deps', 'security', 'performance', 'ui', 'release',
  'validation', 'testing', 'scripts', 'hooks'
];

function validateCommit(message) {
  console.log(`🔍 Validating: "${message}"`);
  
  // Basic format: type(scope): subject
  const regex = /^(\w+)(\([a-z-]+\))?: (.+)$/;
  const match = message.match(regex);
  
  if (!match) {
    console.log('❌ Invalid format. Expected: type(scope): subject');
    return false;
  }
  
  const [, type, scopeWithParens, subject] = match;
  const scope = scopeWithParens ? scopeWithParens.slice(1, -1) : null;
  
  // Validate type
  if (!validTypes.includes(type)) {
    console.log(`❌ Invalid type: ${type}`);
    console.log(`✅ Valid types: ${validTypes.join(', ')}`);
    return false;
  }
  
  // Validate scope (if present)
  if (scope && !validScopes.includes(scope)) {
    console.log(`❌ Invalid scope: ${scope}`);
    console.log(`✅ Valid scopes: ${validScopes.join(', ')}`);
    return false;
  }
  
  // Validate subject
  if (subject.length === 0) {
    console.log('❌ Subject cannot be empty');
    return false;
  }
  
  if (subject.length > 50) {
    console.log(`❌ Subject too long: ${subject.length} chars (max 50)`);
    return false;
  }
  
  if (subject.endsWith('.')) {
    console.log('❌ Subject should not end with period');
    return false;
  }
  
  if (subject[0] !== subject[0].toLowerCase()) {
    console.log('❌ Subject should start with lowercase');
    return false;
  }
  
  console.log('✅ Commit message is valid!');
  return true;
}

// Run validation
const message = process.argv[2];
if (!message) {
  console.log('Usage: node validate-commit.js "commit message"');
  process.exit(1);
}

const isValid = validateCommit(message);
process.exit(isValid ? 0 : 1);