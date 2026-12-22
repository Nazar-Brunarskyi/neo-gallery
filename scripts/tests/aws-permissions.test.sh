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

# Prints the policy document of the resource <name> as minified JSON, the way IAM measures it:
# ${Stage} at its longest (20 characters), a 12-digit account, a 14-character region, the
# partition aws. Reads the subset of YAML the template uses: block maps and lists, plain or
# quoted scalars, !Sub, !Ref Stage and ${AssetBucket.Arn}: <file> <name>
policy_json() {
    awk -v target="$2" '
        function indent(s) { match(s, /^ */); return RLENGTH }
        function esc(v) { gsub(/\\/, "\\\\", v); gsub(/"/, "\\\"", v); return v }
        function scalar(v,    q) {
            q = sprintf("%c", 39)
            sub(/[ ]+#.*$/, "", v)
            sub(/^[ ]+/, "", v)
            sub(/[ ]+$/, "", v)
            if (v ~ /^!Ref[ ]+Stage$/) v = stage
            sub(/^!Sub[ ]+/, "", v)
            if (v ~ ("^" q ".*" q "$") || v ~ /^".*"$/) v = substr(v, 2, length(v) - 2)
            gsub(/\$\{Stage\}/, stage, v)
            gsub(/\$\{AWS::AccountId\}/, account, v)
            gsub(/\$\{AWS::Region\}/, region, v)
            gsub(/\$\{AWS::Partition\}/, "aws", v)
            gsub(/\$\{AssetBucket\.Arn\}/, "arn:aws:s3:::neo-" stage "-cdk-assets-" account "-" region, v)
            return "\"" esc(v) "\""
        }
        # A block of lines at indent <ind>, from line i; leaves the next line in pos.
        function block(i, ind,    out, key, rest, first, isList) {
            isList = (L[i] ~ /^- /)
            out = isList ? "[" : "{"
            first = 1
            while (i <= n && I[i] == ind && ((L[i] ~ /^- /) == isList)) {
                if (!first) out = out ","
                first = 0
                if (isList) {
                    rest = substr(L[i], 3)
                    if (rest ~ /^[A-Za-z0-9:\/_.-]+:( |$)/) {
                        L[i] = rest
                        I[i] = ind + 2
                        out = out block(i, ind + 2)
                        i = pos
                    } else {
                        out = out scalar(rest)
                        i++
                    }
                    continue
                }
                key = L[i]
                sub(/:( .*)?$/, "", key)
                rest = substr(L[i], length(key) + 2)
                sub(/^[ ]+/, "", rest)
                sub(/^#.*$/, "", rest)
                if (rest == "") {
                    out = out "\"" esc(key) "\":" block(i + 1, I[i + 1])
                    i = pos
                } else {
                    out = out "\"" esc(key) "\":" scalar(rest)
                    i++
                }
            }
            pos = i
            return out (isList ? "]" : "}")
        }
        BEGIN {
            stage = "abcdefghijabcdefghij"
            account = "123456789012"
            region = "ap-southeast-4"
        }
        {
            if ($0 ~ /^ *#/ || $0 ~ /^ *$/) next
            if (state == 0 && $0 ~ ("^  " target ":$")) { state = 1; next }
            if (state == 1 && $0 ~ /^ *PolicyDocument:/) { state = 2; top = indent($0); next }
            if (state == 2) {
                if (indent($0) <= top) { state = 3; next }
                n++
                I[n] = indent($0)
                L[n] = substr($0, I[n] + 1)
            }
        }
        END {
            if (n == 0) exit 1
            print block(1, I[1])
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

# IAM refuses a managed policy over 6144 characters, whitespace not counted. Measured at the
# longest stage, so that a stage that passes here never fails in AWS.
cat >"$bad" <<'EOF2'
Resources:
  Small:
    Properties:
      PolicyDocument:
        Version: '2012-10-17'
        Statement:
          # a comment
          - Sid: One
            Effect: Allow
            Action:
              - s3:GetObject
            Resource: !Sub ${AssetBucket.Arn}/*
            Condition:
              StringEquals:
                aws:RequestTag/neo-stage: !Ref Stage
          - Effect: Deny
            Action: iam:GetRole
            Resource: !Sub arn:${AWS::Partition}:iam::${AWS::AccountId}:role/neo-${Stage}-x
  Next:
    Type: X
EOF2
expect_out "9 the policy is read as IAM reads it" \
    '{"Version":"2012-10-17","Statement":[{"Sid":"One","Effect":"Allow","Action":["s3:GetObject"],"Resource":"arn:aws:s3:::neo-abcdefghijabcdefghij-cdk-assets-123456789012-ap-southeast-4/*","Condition":{"StringEquals":{"aws:RequestTag/neo-stage":"abcdefghijabcdefghij"}}},{"Effect":"Deny","Action":"iam:GetRole","Resource":"arn:aws:iam::123456789012:role/neo-abcdefghijabcdefghij-x"}]}' \
    policy_json "$bad" Small
for policy in ExecutionPolicy Boundary; do
    if json=$(policy_json "$TEMPLATE" "$policy"); then
        size=$(printf '%s' "$json" | tr -d ' \t\n' | wc -c | tr -d ' ')
        echo "aws-permissions.test.sh: $policy is $size of 6144 characters at a 20-character stage"
        if [ "$size" -le 6144 ]; then pass; else fail_case "9b $policy fits in 6144 characters" "it has $size"; fi
    else
        fail_case "9b $policy could be read from the template"
    fi
done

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

# Prints the lines of the resource <name>, from its key to the next resource, comments left
# out: <file> <name>
resource_block() {
    awk -v target="$2" '
        $0 ~ ("^  " target ":$") { inside = 1; print; next }
        inside && $0 ~ /^  [A-Za-z]/ { exit }
        inside && $0 !~ /^ *#/ { print }
    ' "$1"
}

# The server's secret (task 17a): one per stage, in this template so that its values outlive
# "Infrastructure down"; created empty, never with a value; deleted with the stack.
resource_block "$TEMPLATE" ServerSecret >"$TEST_TMP/secret"
for line in \
    '    Type: AWS::SecretsManager::Secret' \
    '      Name: !Sub neo-${Stage}-server' \
    "      SecretString: '{}'"; do
    if grep -qxF -- "$line" "$TEST_TMP/secret"; then
        pass
    else
        fail_case "10 the resource ServerSecret has the line '$line'" "$(tr '\n' ' ' <"$TEST_TMP/secret" | head -c 200)"
    fi
done
if grep -qE 'DeletionPolicy|UpdateReplacePolicy|GenerateSecretString' "$TEST_TMP/secret"; then
    fail_case "10b the secret is deleted with the stack and holds no generated value"
else
    pass
fi

# The boundary lets a role read that secret and nothing else of Secrets Manager. The six question
# marks are the six characters that Secrets Manager adds to a secret's ARN.
if json=$(policy_json "$TEMPLATE" Boundary); then
    expected='{"Sid":"ServerReadsItsSecret","Effect":"Allow","Action":"secretsmanager:GetSecretValue","Resource":"arn:aws:secretsmanager:ap-southeast-4:123456789012:secret:neo-abcdefghijabcdefghij-server-??????"}'
    case "$json" in
        *"$expected"*) pass ;;
        *) fail_case "10c the boundary allows GetSecretValue on the server's secret only" "$json" ;;
    esac
else
    fail_case "10c the boundary could be read from the template"
fi
# A star after the name would also match the secret of a stage named <stage>-server
# (neo-dev-server-server-AbCdEf): every secret ARN in the template ends in exactly six ?.
# Prints every secret ARN that is not neo-${Stage}-server-??????, or "none" when the file has no
# secret ARN at all: <file>
odd_secret_arns() {
    arns=$(grep -oE ':secret:[^ ]*' "$1" || true)
    if [ -z "$arns" ]; then
        echo none
    else
        printf '%s\n' "$arns" | grep -vxF ':secret:neo-${Stage}-server-??????' || true
    fi
}
expect_silent "10f every secret ARN is neo-\${Stage}-server-?????? (six ?, no star)" odd_secret_arns "$TEMPLATE"
cat >"$bad" <<'EOF2'
    Resource: !Sub arn:${AWS::Partition}:secretsmanager:${AWS::Region}:${AWS::AccountId}:secret:neo-${Stage}-server-*
    Resource: !Sub arn:${AWS::Partition}:secretsmanager:${AWS::Region}:${AWS::AccountId}:secret:neo-${Stage}-server-??????
EOF2
expect_out "10g the check finds a star after the secret's name" ":secret:neo-\${Stage}-server-*" odd_secret_arns "$bad"
actions=$(grep -oE 'secretsmanager:[A-Za-z]+' "$TEMPLATE" | sort -u | tr '\n' ' ')
if [ "$actions" = "secretsmanager:GetSecretValue " ]; then
    pass
else
    fail_case "10d the one Secrets Manager action of the template is GetSecretValue" "$actions"
fi
# CloudFormation creates and deletes the secret as the admin, with this template; the stacks
# need no right on it, and the server role reads it through its own inline policy.
if json=$(policy_json "$TEMPLATE" ExecutionPolicy); then
    case "$json" in
        *secretsmanager*) fail_case "10e the execution policy has no Secrets Manager right" ;;
        *) pass ;;
    esac
else
    fail_case "10e the execution policy could be read from the template"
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
