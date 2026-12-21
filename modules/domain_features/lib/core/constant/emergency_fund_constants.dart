/// Approved WebView host and routes for this app (`app-qltc.vercel.app`).
const String appWebHost = 'app-qltc.vercel.app';
const String appWebLoginUrl = 'https://app-qltc.vercel.app/login';
const String appWebTermsOfServiceUrl =
    'https://app-qltc.vercel.app/terms-of-service';
const String appWebPrivacyPolicyUrl =
    'https://app-qltc.vercel.app/privacy-policy';
const String appWebDeleteAccountUrl =
    'https://app-qltc.vercel.app/delete-account';

const Set<String> appWebAllowedHosts = {appWebHost};
const Set<String> appWebAllowedPaths = {
  '/login',
  '/terms-of-service',
  '/privacy-policy',
  '/delete-account',
};

/// Emergency fund guide URL (hosted on the approved app web domain).
const String emergencyFundEbookUrl = appWebTermsOfServiceUrl;
