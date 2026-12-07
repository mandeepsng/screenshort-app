# Git Workflow

## 1. Commit and Push Changes

```
git add .
git commit -m "changes"
git push origin master
```

## 2. Upgrade Patch Version

Use this when upgrading to the next patch version (e.g., `2.0.4` → `2.0.5`).

```
# Increment patch version
npm version patch

# Push changes to master
git push origin master

# Push the new version tag
git push origin v2.0.5
```

**Note:** Replace `v2.0.5` with the newly generated version tag.