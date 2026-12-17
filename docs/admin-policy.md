# Group Policy verification

Script 06 sets effective domain account policy via the supported AD cmdlet.
This is not a direct edit of the security template inside Default Domain
Policy; the GPMC account-policy step below is required for persistence.
To prevent a later policy refresh from restoring conflicting values, open
Group Policy Management (`gpmc.msc`), edit **Default Domain Policy** and
set Computer Configuration > Policies > Windows Settings > Security Settings
> Account Policies to match the script: minimum 14 characters, complexity,
24 history, one-day minimum and 90-day maximum age, reversible encryption off;
5 failures, 15-minute lockout and 15-minute reset. Do not set these on Staff OU.

The Staff-linked GPO configures NoControlPanel and a policy Run entry mapping
L: at sign-in. This is a logon mapping, not a Group Policy Preferences Drive Maps
item. For an alternative, configure User Configuration > Preferences > Windows
Settings > Drive Maps > New > Mapped Drive with action Update, location
`\\DC01.lab.local\LabShare` and letter L. Remove the policy Run value if
switching to Preferences, to avoid duplicate mapping.

After signing in with a Staff account, run `gpupdate /force`, sign out and
back in, then run `gpresult /r /scope user` and `Get-PSDrive L`. Confirm
Control Panel is blocked and IT users are unaffected. Verify actual domain
password policy with `Get-ADDefaultDomainPasswordPolicy`.

TODO(Toni): GPMC and effective policy screenshots; mapping can fail if the
share is unreachable at logon. Ensure L: is unused before applying.
