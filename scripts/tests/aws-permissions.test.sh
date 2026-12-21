#!/bin/sh
# Tests for infrastructure/aws/permissions/deployer.yaml, read as text. Run from the
# repository root. Nothing here reaches AWS.
#
# Usage: sh scripts/tests/aws-permissions.test.sh
set -eu

. scripts/tests/lib.sh

TEMPLATE="infrastructure/aws/permissions/deployer.yaml"

# Prints "<line>: <action>" for every action that holds a *, under Action or NotAction,
# written on the key's line or as a list below it: <file>
wild_actions() {
    awk '
        function indent(s) { match(s, /^ */); return RLENGTH }
        function check(v,    q, parts, n, i) {
            q = sprintf("%c", 39)
            sub(/[ ]+#.*$/, "", v)
            gsub("[" q "\"\\[\\] ]", "", v)
            n = split(v, parts, ",")
            for (i = 1; i <= n; i++) if (parts[i] ~ /\*/) print NR ": " parts[i]
        }
        {
            if (match($0, /^ *(- )?(Not)?Action:/)) {
                rest = substr($0, RLENGTH + 1)
                keyind = indent($0)
                if ($0 ~ /^ *- /) keyind += 2
                if (rest ~ /^ *(#.*)?$/) { inlist = 1 } else { inlist = 0; check(rest) }
                next
            }
            if (!inlist) next
            if ($0 ~ /^ *(#.*)?$/) next
            if (indent($0) >= keyind && $0 ~ /^ *- /) {
                v = $0
                sub(/^ *- /, "", v)
                check(v)
                next
            }
            inlist = 0
        }
    ' "$1"
}

# Prints the line of every Resource: '*' (any quoting) that has no comment starting
# "# no resource scope:" in the three lines above it: <file>
unexplained_star() {
    awk '
        BEGIN { q = sprintf("%c", 39) }
        {
            line[NR] = $0
            if ($0 ~ ("^ *(- )?Resource: *[\"" q "]?\\*[\"" q "]? *(#.*)?$")) {
                ok = 0
                for (i = NR - 1; i >= NR - 3 && i >= 1; i--)
                    if (line[i] ~ /^ *# no resource scope:/) ok = 1
                if (!ok) print NR
            }
        }
    ' "$1"
}

# Prints "<line>: <resource>" for every resource that ends in a star right after a colon or a
# slash with no name before it (`function:*`, `distribution/*`, `:::*`), unless its statement
# sits under a comment that starts "# no resource scope: CloudFront" (D-66). A star after a
# name (`stack/neo-${Stage}-infra/*`, `${AssetBucket.Arn}/*`) is a suffix and passes: <file>
bare_star_resources() {
    awk '
        function indent(s) { match(s, /^ */); return RLENGTH }
        function check(v,    q, seg) {
            q = sprintf("%c", 39)
            sub(/[ ]+#.*$/, "", v)
            sub(/^[ ]*(!Sub[ ]+)?/, "", v)
            gsub("[" q "\" ]", "", v)
            if (v !~ /[:\/]\*$/) return
            seg = substr(v, 1, length(v) - 2)
            sub(/^.*[:\/]/, "", seg)
            if (seg ~ /^[A-Za-z-]*$/ && !cf) print NR ": " v
        }
        {
            if ($0 ~ /^ *# no resource scope: CloudFront/) { pending = 1; next }
            if ($0 ~ /^ *#/ || $0 ~ /^ *$/) next
            if ($0 ~ /^ *- (Sid|Effect):/) { cf = pending }
            pending = 0
            if (match($0, /^ *(- )?(Not)?Resource:/)) {
                rest = substr($0, RLENGTH + 1)
                keyind = indent($0)
                if ($0 ~ /^ *- /) keyind += 2
                if (rest ~ /^ *(#.*)?$/) { inlist = 1 } else { inlist = 0; check(rest) }
                next
            }
            if (!inlist) next
            if (indent($0) >= keyind && $0 ~ /^ *- /) {
                v = $0
                sub(/^ *- /, "", v)
                check(v)
                next
            }
            inlist = 0
        }
    ' "$1"
}

# Passes when the command prints nothing: <label> <command...>
expect_silent() {
    label=$1
    shift
    got=$("$@")
    if [ -z "$got" ]; then pass; else fail_case "$label" "$(printf '%s' "$got" | head -n 3 | tr '\n' ' ')"; fi
}

# Passes when the command prints something: <label> <command...>
expect_noisy() {
    label=$1
    shift
    got=$("$@")
    if [ -n "$got" ]; then pass; else fail_case "$label" "the check printed nothing"; fi
}

expect_silent "1 no action is a wildcard" wild_actions "$TEMPLATE"

# The check itself: it catches a wildcard on the key's line, in a list and in a flow list.
bad=$(new_root)/bad.yaml
cat >"$bad" <<'EOF2'
Statement:
  - Effect: Allow
    Action: 's3:*'
  - Action:
      - logs:PutLogEvents
      - "iam:Get*"
    Effect: Allow
  - NotAction: [sts:AssumeRole, "*"]
EOF2
expect_out "1b the check finds every wildcard" "3: s3:*
6: iam:Get*
8: *" wild_actions "$bad"

expect_silent "2 every Resource '*' is explained" unexplained_star "$TEMPLATE"

cat >"$bad" <<'EOF2'
Statement:
  # no resource scope: sts:GetCallerIdentity
  - Effect: Allow
    Action: sts:GetCallerIdentity
    Resource: '*'
  - Effect: Allow
    Action: logs:DescribeLogGroups
    Resource: "*"
  - Effect: Allow
    Resource: *
EOF2
expect_out "2b the check finds an unexplained star" "8
10" unexplained_star "$bad"

expect_silent "2c no resource but CloudFront's (D-66) is a bare star" bare_star_resources "$TEMPLATE"

cat >"$bad" <<'EOF2'
Statement:
  - Effect: Allow
    Action: lambda:GetFunction
    Resource: !Sub arn:${AWS::Partition}:lambda:${AWS::Region}:${AWS::AccountId}:function:*
  - Effect: Allow
    Action: s3:GetObject
    Resource:
      - !Sub arn:${AWS::Partition}:s3:::neo-${Stage}-web-${AWS::AccountId}-${AWS::Region}/*
      - 'arn:aws:s3:::*'
  # no resource scope: CloudFront (D-66)
  - Sid: CloudFront
    Effect: Allow
    Action: cloudfront:GetDistribution
    Resource: !Sub arn:${AWS::Partition}:cloudfront::${AWS::AccountId}:distribution/*
  - Sid: NotCloudFront
    Effect: Allow
    Action: iam:GetRole
    Resource: !Sub arn:${AWS::Partition}:iam::${AWS::AccountId}:role/*
EOF2
expect_out "2d the check finds a bare star outside the CloudFront statement" "4: arn:\${AWS::Partition}:lambda:\${AWS::Region}:\${AWS::AccountId}:function:*
9: arn:aws:s3:::*
18: arn:\${AWS::Partition}:iam::\${AWS::AccountId}:role/*" bare_star_resources "$bad"

if grep -qF "AWS::IAM::AccessKey" "$TEMPLATE"; then
    fail_case "3 the template creates no access key"
else
    pass
fi

for name in deployer cdk-deploy cdk-files cdk-exec cdk-execution boundary; do
    if grep -qE "neo-\\\$\\{Stage\\}-$name([^a-z-]|\$)" "$TEMPLATE"; then
        pass
    else
        fail_case "4 the name neo-\${Stage}-$name appears"
    fi
done

if grep -qi "lookup" "$TEMPLATE"; then
    fail_case "5 the string lookup does not appear"
else
    pass
fi
if grep -qF "ReadOnlyAccess" "$TEMPLATE"; then
    fail_case "5b the string ReadOnlyAccess does not appear"
else
    pass
fi

# A stage named dev must not reach the resources of a stage named dev-2: every name is
# exact, so the pattern neo-${Stage}-* never appears, in a Resource or anywhere else.
if grep -nF 'neo-${Stage}-*' "$TEMPLATE" >"$TEST_TMP/star"; then
    fail_case "6 no resource is neo-\${Stage}-*" "$(head -n 3 "$TEST_TMP/star" | tr '\n' ' ')"
else
    pass
fi

# The web version (D-62): its stack in the deploy role, and its helper and bucket by exact names.
for text in \
    'stack/neo-${Stage}-web/*' \
    'function:neo-${Stage}-web-deploy' \
    'role/neo-${Stage}-web-deploy' \
    'log-group:neo-${Stage}-web-deploy' \
    's3:::neo-${Stage}-web-${AWS::AccountId}-${AWS::Region}'; do
    if grep -qF -- "$text" "$TEMPLATE"; then
        pass
    else
        fail_case "8 the template names $text"
    fi
done
if grep -q '^ *# no resource scope: CloudFront.*D-66' "$TEMPLATE"; then
    pass
else
    fail_case "8b the CloudFront statement sits under a comment that names D-66"
fi

# The change set is the one up.sh names for the stage, so a stage cannot touch the change
# sets of another.
if grep -qF 'changeSet/neo-${Stage}-deploy/*' "$TEMPLATE"; then
    pass
else
    fail_case "7 the change set is changeSet/neo-\${Stage}-deploy/*"
fi
if grep -nF 'changeSet/cdk-deploy-change-set' "$TEMPLATE" >"$TEST_TMP/cs"; then
    fail_case "7b the default change set name of cdk deploy does not appear" "$(head -n 1 "$TEST_TMP/cs")"
else
    pass
fi

finish
