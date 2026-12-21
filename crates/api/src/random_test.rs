use super::RandomNumber;

#[test]
fn random_number_round_trips_as_json() {
    let number = RandomNumber { value: 42 };
    let json = serde_json::to_string(&number).unwrap();
    assert_eq!(json, r#"{"value":42}"#);
    assert_eq!(serde_json::from_str::<RandomNumber>(&json).unwrap(), number);
}
