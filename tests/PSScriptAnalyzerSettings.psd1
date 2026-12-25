@{
    # Rules that say nothing about this program. Every other rule, warnings included, stops the build.
    ExcludeRules = @(
        'PSAvoidUsingPositionalParameters'            # (T 'Key' @(1, 2)) and Join-Path $a $b are clear without names
        'PSUseShouldProcessForStateChangingFunctions' # -WhatIf is for commands of a module, this is a window program
        'PSUseSingularNouns'                          # Get-RunningJobs returns jobs
        'PSUseApprovedVerbs'                          # names known since version 2.x
        'PSReviewUnusedParameter'                     # event handlers get ($s, $e) even when they need only one
        'PSAvoidUsingWriteHost'                       # build scripts talk to a person reading the log
    )
}
