#!/bin/bash
failures=0
check_secrets(){
if grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER=|CVV=|SECRET_KEY='  batches/ scripts/;then 
echo "Fail: Secret Found"
((failures++))
else 
echo "Pass: No Secrets Found"
fi
}
check_batches(){
for file in batches/*.csv
do
if [[ ! -s "$file" ]]; then 
echo "Fail :$file is empty"
((failures++))
continue
fi
while IFS=',' read -r id category status amount extra
do 
if [[ -z "$id" || -z "$category" || -n "$extra" ]]; then
echo"Fail:Invalid columns in $file"
((failures++))
fi
if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then 
echo " Fail: Invalid status $file"
((failures++))
fi
if [[ ! "$amount" =~ ^[0-9]+$ ]]; then
echo "Fail: Invalid amount in $file"
((failures++))
fi
done < "$file"
done
}
check_functional_test(){
if diff  -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
echo "Pass:functional test passed"
else
echo " Failed:Functional test Failed"
((failures++))
fi
}
check_secrets
check_batches
check_functional_test
if (( failures==0));
then
echo "RESULT: ALL CHECKS PASSED!"
exit 0
else
echo "RESULT: $failures CHECK(S) FAILED!" >&2 
exit 1
fi
