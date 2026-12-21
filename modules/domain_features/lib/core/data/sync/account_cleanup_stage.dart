/// Observable cleanup phases. Completion is reported only after all local work succeeds.
enum AccountCleanupStage { idle, saving, localData, stopping, persistence, signingOut, failed }
