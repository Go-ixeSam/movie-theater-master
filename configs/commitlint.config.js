module.exports = {
  extends: ['@commitlint/config-conventional'],
  rules: {
    // Type enum
    'type-enum': [
      2,
      'always',
      [
        'feat',
        'fix', 
        'docs',
        'style',
        'refactor',
        'test',
        'chore',
        'perf',
        'ci',
        'build',
        'revert'
      ]
    ],
    
    // Scope enum for our services
    'scope-enum': [
      2,
      'always',
      [
        // Services
        'booking',
        'payment', 
        'notification',
        'infra',
        
        // Components  
        'database',
        'api',
        'auth',
        'config',
        'docker',
        'docs',
        'deps',
        'security',
        'performance',
        'ui',
        
        // General
        'release'
      ]
    ],
    
    // Subject rules
    'subject-case': [2, 'never', ['pascal-case', 'upper-case']],
    'subject-empty': [2, 'never'],
    'subject-full-stop': [2, 'never', '.'],
    'subject-max-length': [2, 'always', 50],
    
    // Type rules
    'type-case': [2, 'always', 'lower-case'],
    'type-empty': [2, 'never'],
    
    // Scope rules  
    'scope-case': [2, 'always', 'lower-case'],
    
    // Body rules
    'body-leading-blank': [1, 'always'],
    'body-max-line-length': [2, 'always', 72],
    
    // Footer rules
    'footer-leading-blank': [1, 'always'],
  }
};