1. git add + commit (ye sara kaam)
2. package.json version bump (e.g. 1.7.8 → 1.7.9)
3. git push origin master          ← sirf BUILD trigger karega
4. git tag v1.7.9 && git push origin v1.7.9   ← ye PUBLISH/RELEASE trigger karega
5. Jahan bhi app pehle se install hai, uska electron-updater
   agli baar check karega aur naye version ka pata chal jayega


# 1. package.json mein version pehle bump karo
#    "version": "2.0.4"   ← manually edit karo ya niche wali command se

# 2. Commit karo
git add package.json
git commit -m "bump version to 2.0.4"

# 3. master pe push karo (ye sirf BUILD karega, publish nahi — normal)
git push origin master

# 4. Ab tag banao isi commit pe (jahan version already 2.0.4 hai) aur push karo (ye PUBLISH trigger karega)
git tag v2.0.4
git push origin v2.0.4


## OR 

npm version patch   # 2.0.4 → 2.0.5 (package.json version update karta hai)
git push origin master
git push origin v2.0.5   # ye tag push karega
